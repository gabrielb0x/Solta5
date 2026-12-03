import Combine
import CoreBluetooth
import Foundation
import Solta5Core

/// A discovered FE95 peripheral. CoreBluetooth hides the MAC, but the scooter's
/// MiBeacon advertisement carries it, so we can still tell *which* scooter this is.
public struct DiscoveredScooter: Identifiable, Equatable {
    public let id: UUID
    public var name: String
    public var rssi: Int
    public var mac: String?
    public var productId: UInt16?

    public var isScooter5Pro: Bool { productId == MiBeacon.scooter5ProProductId }
}

/// CoreBluetooth central that speaks the FE95 channel protocol via `ChannelLink`.
/// All mutable BLE state lives on a single serial queue, so notifications are
/// delivered to the transport in arrival order with no actor reordering.
final class BLEManager: NSObject, ObservableObject, ChannelLink {
    static let fe95 = CBUUID(string: "FE95")
    private static let sessionNotifications: Set<UInt16> = [Ch.control, Ch.login, Ch.write, Ch.notify, Ch.mcu]

    @Published private(set) var poweredOn = false
    @Published private(set) var unauthorized = false
    @Published private(set) var isScanning = false
    @Published private(set) var discovered: [DiscoveredScooter] = []
    @Published private(set) var connectedRSSI: Int?

    /// Fires on the main queue when the connected scooter drops (not on a user disconnect).
    let linkLost = PassthroughSubject<UUID, Never>()

    private var central: CBCentralManager!
    private let bleQueue = DispatchQueue(label: "solta5.ble", qos: .userInitiated)
    private var wantScan = false
    private var filteredScan = false

    private var peripheralsById: [UUID: CBPeripheral] = [:]
    private var active: CBPeripheral?
    private var chars: [UInt16: CBCharacteristic] = [:]
    private var pendingNotify = Set<UInt16>()
    private var rssiTimer: DispatchSourceTimer?
    private var pendingRSSI: Int?
    private var nextRSSIRequest = 0

    // rx queue (single consumer: the transport loop)
    private var rxItems: [(UInt16, [UInt8])] = []
    private var rxWaiter: (id: Int, timer: DispatchSourceTimer,
                           cont: CheckedContinuation<(sid: UInt16, bytes: [UInt8])?, Never>)?
    private var nextWaiterId = 0
    private var readConts: [UInt16: (id: Int, cont: CheckedContinuation<[UInt8], Error>)] = [:]
    private var nextReadId = 0
    private var pendingWrites: [(id: Int, characteristic: CBCharacteristic, value: Data,
                                 cont: CheckedContinuation<Void, Error>)] = []
    private var nextWriteId = 0

    private var connectCont: CheckedContinuation<Void, Error>?
    private var readyCont: CheckedContinuation<Void, Error>?
    private var opId = 0

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: bleQueue)
    }

    enum BLEError: Error, CustomStringConvertible {
        case notConnected
        case noCharacteristic(UInt16)
        case connectFailed(String)
        case serviceNotFound
        case timeout(String)
        var description: String {
            switch self {
            case .notConnected: return L10n.text("the scooter is not connected")
            case .noCharacteristic(let s): return L10n.format("missing characteristic 0x%@", String(s, radix: 16))
            case .connectFailed(let m): return L10n.format("connect failed: %@", L10n.text(m))
            case .serviceNotFound: return L10n.text("FE95 service not found")
            case .timeout(let what): return L10n.format("%@ timed out — is the scooter on and close by?", L10n.text(what))
            }
        }
    }

    // MARK: - Scan

    /// Scan for Xiaomi FE95 devices. If Bluetooth is still powering up, scanning starts as soon as it is on.
    func startScan(whileBackgrounded: Bool = false) {
        bleQueue.async {
            if self.wantScan, self.filteredScan == whileBackgrounded, self.central.isScanning { return }
            self.wantScan = true
            self.filteredScan = whileBackgrounded
            guard self.central.state == .poweredOn else { return }
            self.scan()
        }
    }

    func stopScan() {
        bleQueue.async {
            self.wantScan = false
            self.central.stopScan()
            self.publish { self.isScanning = false }
        }
    }

    private func scan() {
        central.stopScan()
        peripheralsById = peripheralsById.filter { $0.key == active?.identifier }
        publish { self.discovered = []; self.isScanning = true }
        // iOS requires a service filter when scanning in the background. Foreground
        // advertisements may carry FE95 only in service data, so scan unfiltered there.
        central.scanForPeripherals(withServices: filteredScan ? [Self.fe95] : nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    // MARK: - Connect

    /// Connect to a discovered peripheral and prepare the FE95 characteristics
    /// (notifications enabled before returning, so the login's first reply is not missed).
    func connectAndPrepare(id: UUID, timeout: TimeInterval = 15) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            bleQueue.async {
                guard let p = self.peripheralsById[id] ?? self.central.retrievePeripherals(withIdentifiers: [id]).first else {
                    cont.resume(throwing: BLEError.connectFailed("scooter not found — wake it up and try again"))
                    return
                }
                self.peripheralsById[id] = p
                self.wantScan = false
                self.central.stopScan()
                self.publish { self.isScanning = false }
                if let old = self.active, old.identifier != id { self.central.cancelPeripheralConnection(old) }
                self.failPending(BLEError.connectFailed("superseded by a new connection"))
                self.active = p
                p.delegate = self
                self.chars = [:]
                self.rxItems.removeAll()
                self.connectCont = cont
                self.opId += 1
                let op = self.opId
                self.central.connect(p, options: nil)
                self.bleQueue.asyncAfter(deadline: .now() + timeout) {
                    guard op == self.opId, let c = self.connectCont else { return }
                    self.connectCont = nil
                    self.central.cancelPeripheralConnection(p)
                    c.resume(throwing: BLEError.timeout("Connection"))
                }
            }
        }
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            bleQueue.async {
                guard let p = self.active, p.state == .connected else { cont.resume(throwing: BLEError.notConnected); return }
                self.readyCont = cont
                self.opId += 1
                let op = self.opId
                p.discoverServices([BLEManager.fe95])
                self.bleQueue.asyncAfter(deadline: .now() + 12) {
                    guard op == self.opId, let c = self.readyCont else { return }
                    self.readyCont = nil
                    c.resume(throwing: BLEError.timeout("Service discovery"))
                }
            }
        }
    }

    func disconnect() {
        bleQueue.async {
            let p = self.active
            self.active = nil   // cleared first: the delegate then treats the drop as intentional
            self.failPending(BLEError.notConnected)
            if let p = p { self.central.cancelPeripheralConnection(p) }
            self.chars = [:]
            self.rxItems.removeAll()
        }
    }

    /// Resume every waiter (bleQueue only).
    private func failPending(_ error: Error) {
        stopRSSIMonitoring()
        opId += 1
        connectCont?.resume(throwing: error); connectCont = nil
        readyCont?.resume(throwing: error); readyCont = nil
        for (_, read) in readConts { read.cont.resume(throwing: error) }
        readConts.removeAll()
        for write in pendingWrites { write.cont.resume(throwing: error) }
        pendingWrites.removeAll()
        resumeReceiver(with: nil)
    }

    // MARK: - Connected signal strength

    /// The app enables this only for an authenticated foreground connection.
    func setRSSIMonitoring(_ enabled: Bool) {
        bleQueue.async {
            guard enabled, let peripheral = self.active, peripheral.state == .connected else {
                self.stopRSSIMonitoring()
                return
            }
            guard self.rssiTimer == nil else { return }
            let timer = DispatchSource.makeTimerSource(queue: self.bleQueue)
            self.rssiTimer = timer
            timer.schedule(deadline: .now(), repeating: .seconds(3), leeway: .milliseconds(200))
            timer.setEventHandler { [weak self] in self?.requestRSSI() }
            timer.activate()
        }
    }

    private func requestRSSI() {
        guard rssiTimer != nil, let peripheral = active, peripheral.state == .connected else { return }
        guard pendingRSSI == nil else { return }
        nextRSSIRequest &+= 1
        let request = nextRSSIRequest
        pendingRSSI = request
        peripheral.readRSSI()
        bleQueue.asyncAfter(deadline: .now() + .seconds(1)) { [weak self] in
            guard let self, self.pendingRSSI == request else { return }
            self.pendingRSSI = nil
            self.publishRSSI(nil)
        }
    }

    private func stopRSSIMonitoring() {
        rssiTimer?.cancel()
        rssiTimer = nil
        pendingRSSI = nil
        publishRSSI(nil)
    }

    private func publishRSSI(_ value: Int?) {
        publish { [weak self] in
            guard let self, self.connectedRSSI != value else { return }
            self.connectedRSSI = value
        }
    }

    // MARK: - ChannelLink

    func write(sid: UInt16, data: [UInt8], withResponse: Bool) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            bleQueue.async {
                guard let p = self.active, p.state == .connected else { cont.resume(throwing: BLEError.notConnected); return }
                guard let ch = self.chars[sid] else { cont.resume(throwing: BLEError.noCharacteristic(sid)); return }
                // Use what the characteristic supports; iOS silently drops a mismatched write type.
                let canWithout = ch.properties.contains(.writeWithoutResponse)
                let type: CBCharacteristicWriteType = (withResponse && ch.properties.contains(.write)) || !canWithout
                    ? .withResponse : .withoutResponse
                if type == .withoutResponse && !p.canSendWriteWithoutResponse {
                    let id = self.nextWriteId
                    self.nextWriteId += 1
                    self.pendingWrites.append((id, ch, Data(data), cont)) // flushed in peripheralIsReady
                    self.bleQueue.asyncAfter(deadline: .now() + .milliseconds(450)) {
                        guard let index = self.pendingWrites.firstIndex(where: { $0.id == id }) else { return }
                        let write = self.pendingWrites.remove(at: index)
                        write.cont.resume(throwing: BLEError.timeout("Bluetooth write"))
                    }
                    return
                }
                p.writeValue(Data(data), for: ch, type: type)
                // Fire-and-forget (matches the JS transport): writes are serialized on bleQueue.
                cont.resume()
            }
        }
    }

    func maximumUnacknowledgedWriteLength(sid: UInt16) async -> Int {
        await withCheckedContinuation { cont in
            bleQueue.async {
                guard let peripheral = self.active, peripheral.state == .connected,
                      self.chars[sid]?.properties.contains(.writeWithoutResponse) == true else {
                    cont.resume(returning: 0)
                    return
                }
                cont.resume(returning: peripheral.maximumWriteValueLength(for: .withoutResponse))
            }
        }
    }

    func readValue(sid: UInt16) async throws -> [UInt8] {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[UInt8], Error>) in
            bleQueue.async {
                guard let p = self.active, p.state == .connected else { cont.resume(throwing: BLEError.notConnected); return }
                guard let ch = self.chars[sid] else { cont.resume(throwing: BLEError.noCharacteristic(sid)); return }
                self.readConts[sid]?.cont.resume(throwing: BLEError.connectFailed("read superseded"))
                let id = self.nextReadId
                self.nextReadId += 1
                self.readConts[sid] = (id, cont)
                p.readValue(for: ch)
                self.bleQueue.asyncAfter(deadline: .now() + .milliseconds(900)) {
                    guard let read = self.readConts[sid], read.id == id else { return }
                    self.readConts[sid] = nil
                    read.cont.resume(throwing: BLEError.timeout("Characteristic read"))
                }
            }
        }
    }

    func nextNotification(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
        await withCheckedContinuation { (cont: CheckedContinuation<(sid: UInt16, bytes: [UInt8])?, Never>) in
            bleQueue.async {
                if !self.rxItems.isEmpty { cont.resume(returning: self.rxItems.removeFirst()); return }
                if self.active == nil { cont.resume(returning: nil); return }
                self.resumeReceiver(with: nil)
                let id = self.nextWaiterId
                self.nextWaiterId += 1
                let timer = DispatchSource.makeTimerSource(queue: self.bleQueue)
                self.rxWaiter = (id, timer, cont)
                timer.schedule(deadline: .now() + .milliseconds(max(0, timeoutMs)))
                timer.setEventHandler { [weak self] in
                    guard let self, self.rxWaiter?.id == id else { return }
                    self.resumeReceiver(with: nil)
                }
                timer.activate()
            }
        }
    }

    func clearRx() {
        bleQueue.async { self.rxItems.removeAll() }
    }

    // MARK: - Helpers

    private func publish(_ work: @escaping () -> Void) {
        DispatchQueue.main.async(execute: work)
    }

    /// 16-bit short id from a characteristic UUID, matching `sidOf` in transport.js.
    private static func sid(of uuid: CBUUID) -> UInt16 {
        let d = [UInt8](uuid.data)
        if d.count == 2 { return (UInt16(d[0]) << 8) | UInt16(d[1]) }
        if d.count >= 4 { return (UInt16(d[2]) << 8) | UInt16(d[3]) }
        return 0
    }

    private func deliver(sid: UInt16, bytes: [UInt8]) {
        if let read = readConts[sid] {
            readConts[sid] = nil
            read.cont.resume(returning: bytes)
            return
        }
        if rxWaiter != nil {
            resumeReceiver(with: (sid, bytes))
        } else {
            rxItems.append((sid, bytes))
        }
    }

    private func resumeReceiver(with packet: (sid: UInt16, bytes: [UInt8])?) {
        guard let waiter = rxWaiter else { return }
        rxWaiter = nil
        waiter.timer.cancel()
        waiter.cont.resume(returning: packet)
    }

    private func finishPrepare() {
        readyCont?.resume()
        readyCont = nil
    }
}

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ cm: CBCentralManager) {
        let on = cm.state == .poweredOn
        let denied = cm.state == .unauthorized
        publish { self.poweredOn = on; self.unauthorized = denied }
        if on && wantScan {
            scan()
        } else if !on {
            publish { self.isScanning = false }
            if active != nil {
                let id = active!.identifier
                active = nil
                failPending(BLEError.notConnected)
                publish { self.linkLost.send(id) }
            }
        }
    }

    func centralManager(_ cm: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let uuids = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []
        let serviceData = advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data]
        let fe95Data = serviceData?[BLEManager.fe95]
        guard uuids.contains(BLEManager.fe95) || fe95Data != nil else { return }

        peripheralsById[peripheral.identifier] = peripheral
        let beacon = fe95Data.flatMap { MiBeacon(serviceData: [UInt8]($0)) }
        let advName = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name
        let rssi = RSSI.intValue == 127 ? -100 : RSSI.intValue
        let entry = DiscoveredScooter(id: peripheral.identifier,
                                      name: advName ?? (beacon?.isScooter5Pro == true ? "Xiaomi Scooter 5 Pro" : "Xiaomi device"),
                                      rssi: rssi, mac: beacon?.mac, productId: beacon?.productId)
        publish {
            if let idx = self.discovered.firstIndex(where: { $0.id == entry.id }) {
                var cur = self.discovered[idx]
                cur.rssi = entry.rssi
                if advName != nil { cur.name = entry.name }
                if entry.mac != nil { cur.mac = entry.mac }
                if entry.productId != nil { cur.productId = entry.productId }
                if cur != self.discovered[idx] { self.discovered[idx] = cur }
            } else {
                self.discovered.append(entry)
            }
        }
    }

    func centralManager(_ cm: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard peripheral.identifier == active?.identifier else { return }
        connectCont?.resume()
        connectCont = nil
    }

    func centralManager(_ cm: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard peripheral.identifier == active?.identifier else { return }
        connectCont?.resume(throwing: BLEError.connectFailed(error?.localizedDescription ?? "unknown"))
        connectCont = nil
    }

    func centralManager(_ cm: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard peripheral.identifier == active?.identifier else { return }   // intentional disconnects cleared `active`
        active = nil
        chars = [:]
        failPending(BLEError.connectFailed(error?.localizedDescription ?? "disconnected"))
        let id = peripheral.identifier
        publish { self.linkLost.send(id) }
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard peripheral === active, peripheral.state == .connected, pendingRSSI != nil else { return }
        pendingRSSI = nil
        let value = RSSI.intValue
        publishRSSI(error == nil && (-127...20).contains(value) ? value : nil)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard peripheral === active else { return }
        guard let svc = peripheral.services?.first(where: { $0.uuid == BLEManager.fe95 }) else {
            readyCont?.resume(throwing: BLEError.serviceNotFound)
            readyCont = nil
            return
        }
        peripheral.discoverCharacteristics(nil, for: svc)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral === active else { return }
        pendingNotify.removeAll()
        for ch in service.characteristics ?? [] {
            let s = BLEManager.sid(of: ch.uuid)
            chars[s] = ch
            if Self.sessionNotifications.contains(s), ch.properties.contains(.notify) || ch.properties.contains(.indicate) {
                pendingNotify.insert(s)
                peripheral.setNotifyValue(true, for: ch)
            }
        }
        if pendingNotify.isEmpty { finishPrepare(); return }
        // Fallback: don't hang if a characteristic never confirms its CCCD write.
        let op = opId
        bleQueue.asyncAfter(deadline: .now() + 3) {
            if op == self.opId { self.finishPrepare() }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === active else { return }
        let sid = BLEManager.sid(of: characteristic.uuid)
        if let error, [Ch.control, Ch.login, Ch.write, Ch.notify].contains(sid), let ready = readyCont {
            readyCont = nil
            ready.resume(throwing: error)
        }
        pendingNotify.remove(sid)
        if pendingNotify.isEmpty { finishPrepare() }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === active else { return }
        let s = BLEManager.sid(of: characteristic.uuid)
        if let error {
            readConts.removeValue(forKey: s)?.cont.resume(throwing: error)
            return
        }
        let bytes = [UInt8](characteristic.value ?? Data())
        deliver(sid: s, bytes: bytes)
    }

    func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral) {
        guard peripheral === active else { return }
        while !pendingWrites.isEmpty && peripheral.canSendWriteWithoutResponse {
            let write = pendingWrites.removeFirst()
            peripheral.writeValue(write.value, for: write.characteristic, type: .withoutResponse)
            write.cont.resume()
        }
    }
}
