import Combine
import CoreBluetooth
import Foundation
import Solta5Core

/// A discovered FE95 peripheral (CoreBluetooth hides the MAC — like Web Bluetooth,
/// the stable per-app id is `peripheral.identifier`).
public struct DiscoveredScooter: Identifiable, Equatable {
    public let id: UUID
    public let name: String
    public var rssi: Int
}

/// CoreBluetooth central that speaks the FE95 channel protocol via `ChannelLink`.
/// All mutable BLE state lives on a single serial queue, so notifications are
/// delivered to the transport in arrival order with no actor reordering.
final class BLEManager: NSObject, ObservableObject, ChannelLink {
    static let fe95 = CBUUID(string: "FE95")

    @Published private(set) var poweredOn = false
    @Published private(set) var isScanning = false
    @Published private(set) var discovered: [DiscoveredScooter] = []

    private var central: CBCentralManager!
    private let bleQueue = DispatchQueue(label: "solta5.ble")

    private var peripheralsById: [UUID: CBPeripheral] = [:]
    private var active: CBPeripheral?
    private var chars: [UInt16: CBCharacteristic] = [:]

    // rx queue (single consumer: the transport loop)
    private var rxItems: [(UInt16, [UInt8])] = []
    private var rxWaiter: (id: Int, cont: CheckedContinuation<(sid: UInt16, bytes: [UInt8])?, Never>)?
    private var nextWaiterId = 0
    private var readConts: [UInt16: CheckedContinuation<[UInt8], Error>] = [:]

    private var connectCont: CheckedContinuation<Void, Error>?
    private var readyCont: CheckedContinuation<Void, Error>?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: bleQueue)
    }

    enum BLEError: Error, CustomStringConvertible {
        case notConnected
        case noCharacteristic(UInt16)
        case connectFailed(String)
        case serviceNotFound
        var description: String {
            switch self {
            case .notConnected: return "not connected"
            case .noCharacteristic(let s): return "missing characteristic 0x\(String(s, radix: 16))"
            case .connectFailed(let m): return "connect failed: \(m)"
            case .serviceNotFound: return "FE95 service not found"
            }
        }
    }

    // MARK: - Scan

    func startScan() {
        bleQueue.async {
            guard self.central.state == .poweredOn else { return }
            self.publish { self.discovered = []; self.isScanning = true }
            self.peripheralsById.removeAll()
            self.central.scanForPeripherals(withServices: [BLEManager.fe95], options: nil)
        }
    }

    func stopScan() {
        bleQueue.async {
            self.central.stopScan()
            self.publish { self.isScanning = false }
        }
    }

    /// Connect to a discovered peripheral and prepare the FE95 characteristics.
    func connectAndPrepare(id: UUID) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            bleQueue.async {
                guard let p = self.peripheralsById[id] else { cont.resume(throwing: BLEError.connectFailed("unknown peripheral")); return }
                self.central.stopScan()
                self.publish { self.isScanning = false }
                self.active = p
                p.delegate = self
                self.chars = [:]
                self.connectCont = cont
                self.central.connect(p, options: nil)
            }
        }
        // after connect, discover + enable notifications
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            bleQueue.async {
                guard let p = self.active else { cont.resume(throwing: BLEError.notConnected); return }
                self.readyCont = cont
                p.discoverServices([BLEManager.fe95])
            }
        }
    }

    func disconnect() {
        bleQueue.async {
            if let p = self.active { self.central.cancelPeripheralConnection(p) }
            self.active = nil
            self.chars = [:]
            self.rxItems.removeAll()
        }
    }

    // MARK: - ChannelLink

    func write(sid: UInt16, data: [UInt8], withResponse: Bool) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            bleQueue.async {
                guard let p = self.active else { cont.resume(throwing: BLEError.notConnected); return }
                guard let ch = self.chars[sid] else { cont.resume(throwing: BLEError.noCharacteristic(sid)); return }
                p.writeValue(Data(data), for: ch, type: withResponse ? .withResponse : .withoutResponse)
                // Fire-and-forward (matches the JS transport): writes are serialized on bleQueue.
                cont.resume()
            }
        }
    }

    func readValue(sid: UInt16) async throws -> [UInt8] {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[UInt8], Error>) in
            bleQueue.async {
                guard let p = self.active else { cont.resume(throwing: BLEError.notConnected); return }
                guard let ch = self.chars[sid] else { cont.resume(throwing: BLEError.noCharacteristic(sid)); return }
                self.readConts[sid] = cont
                p.readValue(for: ch)
            }
        }
    }

    func nextNotification(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
        await withCheckedContinuation { (cont: CheckedContinuation<(sid: UInt16, bytes: [UInt8])?, Never>) in
            bleQueue.async {
                if !self.rxItems.isEmpty { cont.resume(returning: self.rxItems.removeFirst()); return }
                let id = self.nextWaiterId
                self.nextWaiterId += 1
                self.rxWaiter = (id, cont)
                self.bleQueue.asyncAfter(deadline: .now() + .milliseconds(max(0, timeoutMs))) {
                    if self.rxWaiter?.id == id {
                        self.rxWaiter = nil
                        cont.resume(returning: nil)
                    }
                }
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
        if let cont = readConts[sid] {
            readConts[sid] = nil
            cont.resume(returning: bytes)
            return
        }
        if let w = rxWaiter {
            rxWaiter = nil
            w.cont.resume(returning: (sid, bytes))
        } else {
            rxItems.append((sid, bytes))
        }
    }
}

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ cm: CBCentralManager) {
        let on = cm.state == .poweredOn
        publish { self.poweredOn = on }
    }

    func centralManager(_ cm: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        peripheralsById[peripheral.identifier] = peripheral
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? "Scooter"
        let entry = DiscoveredScooter(id: peripheral.identifier, name: name, rssi: RSSI.intValue)
        publish {
            if let idx = self.discovered.firstIndex(where: { $0.id == entry.id }) {
                self.discovered[idx].rssi = entry.rssi
            } else {
                self.discovered.append(entry)
            }
        }
    }

    func centralManager(_ cm: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connectCont?.resume()
        connectCont = nil
    }

    func centralManager(_ cm: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        connectCont?.resume(throwing: BLEError.connectFailed(error?.localizedDescription ?? "unknown"))
        connectCont = nil
    }

    func centralManager(_ cm: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        // wake any pending read/notification waiter so the transport loop unblocks
        for (_, cont) in readConts { cont.resume(throwing: BLEError.notConnected) }
        readConts.removeAll()
        if let w = rxWaiter { rxWaiter = nil; w.cont.resume(returning: nil) }
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let svc = peripheral.services?.first(where: { $0.uuid == BLEManager.fe95 }) else {
            readyCont?.resume(throwing: BLEError.serviceNotFound)
            readyCont = nil
            return
        }
        peripheral.discoverCharacteristics(nil, for: svc)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for ch in service.characteristics ?? [] {
            let s = BLEManager.sid(of: ch.uuid)
            chars[s] = ch
            if ch.properties.contains(.notify) || ch.properties.contains(.indicate) {
                peripheral.setNotifyValue(true, for: ch)
            }
        }
        readyCont?.resume()
        readyCont = nil
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        let s = BLEManager.sid(of: characteristic.uuid)
        let bytes = [UInt8](characteristic.value ?? Data())
        deliver(sid: s, bytes: bytes)
    }
}
