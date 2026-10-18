import Combine
import Foundation
import Solta5Core
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct ScooterProfile: Codable, Identifiable, Equatable {
    var id: String        // peripheral.identifier UUID string
    var name: String
    var ltmkHex: String
    var mac: String?
    var did: String?
}

struct EventLine: Identifiable, Equatable {
    let id: Int
    let time: String
    let message: String
}

@MainActor
final class AppModel: ObservableObject {
    enum Phase: Equatable { case idle, connecting, login, ready, error }

    // Cloud
    let cloud = XiaomiCloud()
    @Published var cloudLoggedIn = false
    @Published var cloudBusy = false
    @Published var cloudDevices: [XiaomiCloud.CloudDevice] = []
    @Published var needs2FA = false
    @Published var qr: XiaomiCloud.QrLogin?
    @Published var qrImage: Data?

    // BLE / session
    let ble = BLEManager()
    @Published var phase: Phase = .idle
    @Published var statusMessage = ""
    @Published var properties: [String: FormattedProperty] = [:]
    @Published var events: [EventLine] = []
    @Published var writeEnabled = false
    @Published var rideMode = false
    @Published var lastUpdate = "—"
    @Published var errorText: String?

    // Profiles + pending key
    @Published var profiles: [ScooterProfile] = []
    @Published var currentProfile: ScooterProfile?
    @Published var pendingLtmkHex: String?
    @Published var pendingDeviceName: String?
    private var pendingDid: String?
    private var pendingMac: String?

    private var transport: Transport?
    private var spec: SpecClient?
    private var pollTask: Task<Void, Never>?
    private var unitMult = 1.0
    private var eventSeq = 0
    private var pendingSets: [(key: String, typeCode: Int, value: Int)] = []

    private let profilesKey = "solta5.profiles"
    private let sessionKey = "solta5.micloud.session"
    private let pinKey = "solta5.pin.sha256"

    private var cancellables = Set<AnyCancellable>()

    init() {
        loadProfiles()
        restoreCloudSession()
        // BLEManager is a nested ObservableObject — forward its changes so views
        // observing AppModel update when scan results / Bluetooth state change.
        ble.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Events / status

    private func addEvent(_ message: String) {
        eventSeq += 1
        let df = DateFormatter(); df.dateFormat = "HH:mm:ss"
        events.append(EventLine(id: eventSeq, time: df.string(from: Date()), message: message))
        if events.count > 300 { events.removeFirst(events.count - 300) }
    }

    private func setStatus(_ phase: Phase, _ message: String) {
        self.phase = phase
        statusMessage = message
        let df = DateFormatter(); df.dateFormat = "HH:mm:ss"
        lastUpdate = df.string(from: Date())
    }

    // MARK: - Cloud session persistence

    private func restoreCloudSession() {
        guard let data = UserDefaults.standard.data(forKey: sessionKey),
              let saved = try? JSONDecoder().decode(XiaomiCloud.SavedSession.self, from: data) else { return }
        cloud.restore(saved)
        cloudLoggedIn = cloud.isLoggedIn
    }

    private func persistCloudSession() {
        if let s = cloud.exportSession(), let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: sessionKey)
        }
    }

    func logOutCloud() {
        UserDefaults.standard.removeObject(forKey: sessionKey)
        cloudLoggedIn = false
        cloudDevices = []
    }

    // MARK: - Cloud login

    func loginPassword(username: String, password: String) async {
        cloudBusy = true; errorText = nil; needs2FA = false
        defer { cloudBusy = false }
        do {
            try await cloud.loginPassword(username: username, password: password)
            cloudLoggedIn = cloud.isLoggedIn
            persistCloudSession()
        } catch XiaomiCloud.CloudError.twoFactorRequired {
            needs2FA = true
        } catch {
            errorText = "\(error)"
        }
    }

    func submit2FA(code: String) async {
        cloudBusy = true; errorText = nil
        defer { cloudBusy = false }
        do {
            try await cloud.submitEmail2FA(code: code)
            cloudLoggedIn = cloud.isLoggedIn
            needs2FA = false
            persistCloudSession()
        } catch {
            errorText = "\(error)"
        }
    }

    func startQR() async {
        cloudBusy = true; errorText = nil; qrImage = nil
        defer { cloudBusy = false }
        do {
            let q = try await cloud.qrStart()
            qr = q
            qrImage = try? await cloud.qrImageData(q.imageURL)
        } catch {
            errorText = "\(error)"
        }
    }

    func waitForQRScan() async {
        guard let q = qr else { return }
        do {
            try await cloud.qrWaitForScan(q)
            cloudLoggedIn = cloud.isLoggedIn
            qr = nil; qrImage = nil
            persistCloudSession()
        } catch {
            errorText = "\(error)"
        }
    }

    // MARK: - Cloud devices + LTMK

    func loadDevices() async {
        cloudBusy = true; errorText = nil
        defer { cloudBusy = false }
        do {
            cloudDevices = try await cloud.listDevices()
            if cloudDevices.isEmpty { errorText = "No devices found on this account." }
        } catch {
            errorText = "\(error)"
        }
    }

    /// Fetch the LTMK for a cloud device and hold it as the key to bind to a scanned scooter.
    func selectCloudDevice(_ device: XiaomiCloud.CloudDevice, pincode: String? = nil) async {
        cloudBusy = true; errorText = nil
        defer { cloudBusy = false }
        do {
            let ltmk = try await cloud.fetchLtmk(did: device.did, country: device.country, pincode: pincode)
            pendingLtmkHex = Bytes.hex(ltmk)
            pendingDeviceName = device.name
            pendingDid = device.did
            pendingMac = device.mac
            addEvent("Loaded key for \(device.name) — now pick it over Bluetooth")
        } catch XiaomiCloud.CloudError.pinRequired {
            errorText = "This key is PIN-protected — enter the Mi Home sharing PIN."
        } catch {
            errorText = "\(error)"
        }
    }

    func setManualLtmk(hex: String, name: String) {
        pendingLtmkHex = hex.lowercased()
        pendingDeviceName = name
        pendingDid = nil; pendingMac = nil
    }

    // MARK: - Profiles

    private func loadProfiles() {
        if let data = UserDefaults.standard.data(forKey: profilesKey),
           let list = try? JSONDecoder().decode([ScooterProfile].self, from: data) {
            profiles = list
        }
    }

    private func saveProfiles() {
        if let data = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(data, forKey: profilesKey)
        }
    }

    func profile(for id: UUID) -> ScooterProfile? { profiles.first(where: { $0.id == id.uuidString }) }

    func deleteProfile(_ profile: ScooterProfile) {
        profiles.removeAll { $0.id == profile.id }
        saveProfiles()
        if currentProfile?.id == profile.id { currentProfile = nil }
    }

    func renameProfile(_ profile: ScooterProfile, to name: String) {
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[idx].name = name
            saveProfiles()
        }
    }

    // MARK: - Connect

    /// Bind a scanned peripheral to the pending LTMK (new profile) then connect.
    func connectNew(peripheralId: UUID) async {
        guard let hex = pendingLtmkHex, Bytes.fromHex(hex)?.count == 32 else {
            errorText = "Load a scooter key from your Xiaomi account first (or enter one manually)."
            return
        }
        let profile = ScooterProfile(id: peripheralId.uuidString,
                                     name: pendingDeviceName ?? "My scooter",
                                     ltmkHex: hex, mac: pendingMac, did: pendingDid)
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) { profiles[idx] = profile } else { profiles.append(profile) }
        saveProfiles()
        await connect(profile: profile, peripheralId: peripheralId)
    }

    func connectSaved(_ profile: ScooterProfile, peripheralId: UUID) async {
        await connect(profile: profile, peripheralId: peripheralId)
    }

    private func connect(profile: ScooterProfile, peripheralId: UUID) async {
        guard let ltmk = Bytes.fromHex(profile.ltmkHex), ltmk.count == 32 else {
            errorText = "Invalid LTMK for this profile."; return
        }
        currentProfile = profile
        properties = [:]
        setStatus(.connecting, "Connecting…")
        do {
            try await ble.connectAndPrepare(id: peripheralId)
            let t = Transport(link: ble)
            transport = t
            setStatus(.login, "Key exchange (ECDH + AES-CCM)…")
            let sk = try await LoginFlow.login(t, ltmk32: ltmk)
            spec = SpecClient(transport: t, sessionKey: sk)
            setStatus(.ready, "LOGIN OK")
            addEvent("LOGIN OK")
            startPolling()
        } catch {
            setStatus(.error, "\(error)")
            addEvent("Error: \(error)")
        }
    }

    func disconnect() {
        pollTask?.cancel()
        pollTask = nil
        ble.disconnect()
        transport = nil
        spec = nil
        setRideMode(false)
        setStatus(.idle, "")
    }

    // MARK: - Polling

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in await self?.pollLoop() }
    }

    private func pollLoop() async {
        guard let spec = spec else { return }
        // units first so distances/speeds convert correctly
        await readOne(3, 5)
        for (s, p) in Catalog.logSet {
            if Task.isCancelled { return }
            await readOne(s, p)
            await sleep(350)
        }
        let dynamicNoUnit = Catalog.dynamicSet.filter { !($0.0 == 3 && $0.1 == 5) }
        var lastStatic = Date.distantPast
        setStatus(.ready, "Polling live properties ~every 3s; slow set ~60s")
        while !Task.isCancelled {
            for (s, p) in dynamicNoUnit {
                if Task.isCancelled { return }
                await applyPendingSets()
                await readOne(s, p)
                await sleep(350)
            }
            if Date().timeIntervalSince(lastStatic) >= 60 {
                for (s, p) in Catalog.staticSet {
                    if Task.isCancelled { return }
                    await applyPendingSets()
                    await readOne(s, p)
                    await sleep(350)
                }
                lastStatic = Date()
            }
            let idleUntil = Date().addingTimeInterval(1.0)
            while Date() < idleUntil {
                if Task.isCancelled { return }
                if !pendingSets.isEmpty { await applyPendingSets(); break }
                await sleep(150)
            }
        }
        _ = spec
    }

    @discardableResult
    private func readOne(_ siid: Int, _ piid: Int) async -> FormattedProperty? {
        guard let spec = spec else { return nil }
        let key = "\(siid).\(piid)"
        do {
            guard let obj = try await spec.get(siid: siid, piid: piid) else {
                properties[key] = FormattedProperty(key: key, siid: siid, piid: piid,
                                                    name: Catalog.names[key] ?? "?", label: Catalog.labels[key] ?? key,
                                                    type: "?", secret: false, text: "no response", num: nil, rides: nil,
                                                    groups: Catalog.propGroups[key] ?? [])
                return nil
            }
            if key == "3.5", obj.status == 0 {
                let d = Spec.decodeValue(tcode: obj.tcode, obj.value)
                if case .int(let n) = d { unitMult = Catalog.unitMultiplier(Double(n)) }
            }
            var fmt = Catalog.format(siid: siid, piid: piid, tcode: obj.tcode, value: obj.value ?? [], unitMult: unitMult)
            if let st = obj.status, st != 0 {
                fmt = FormattedProperty(key: fmt.key, siid: fmt.siid, piid: fmt.piid, name: fmt.name, label: fmt.label,
                                        type: fmt.type, secret: fmt.secret, text: fmt.text + " [status=\(st)]",
                                        num: fmt.num, rides: fmt.rides, groups: fmt.groups)
            }
            properties[key] = fmt
            lastUpdate = { let df = DateFormatter(); df.dateFormat = "HH:mm:ss"; return df.string(from: Date()) }()
            return fmt
        } catch {
            addEvent("read \(key) error: \(error)")
            return nil
        }
    }

    // MARK: - SET (control)

    func enqueueToggle(key: String) {
        guard writeEnabled, let w = Catalog.writable[key] else { return }
        let p = properties[key]
        var next: Int
        if let values = w.values, !values.isEmpty {
            let cur = p?.num.map { Int($0) } ?? values[0]
            let idx = values.firstIndex(of: cur) ?? -1
            next = values[(idx + 1) % values.count]
        } else {
            let cur = (p?.text == "on") ? 1 : 0
            next = cur == 0 ? 1 : 0
        }
        pendingSets.append((key: key, typeCode: w.type, value: next))
        addEvent("queued \(Catalog.labels[key] ?? key) = \(next)")
    }

    private func applyPendingSets() async {
        guard let spec = spec else { return }
        while !pendingSets.isEmpty {
            let item = pendingSets.removeFirst()
            let parts = item.key.split(separator: ".").compactMap { Int($0) }
            guard parts.count == 2 else { continue }
            let valBytes: [UInt8] = item.typeCode == 0 ? [item.value != 0 ? 1 : 0] : [UInt8(item.value & 0xff)]
            let label = Catalog.labels[item.key] ?? item.key
            addEvent("SET \(label) = \(item.value) — sending")
            do {
                let res = try await spec.set(siid: parts[0], piid: parts[1], typeCode: item.typeCode, value: valBytes)
                if res.ok {
                    addEvent("SET \(label) → \(item.value): accepted")
                    await sleep(300)
                    await readOne(parts[0], parts[1])
                } else {
                    addEvent("SET \(label) → \(item.value): REJECTED (status=\(res.status.map(String.init) ?? "?"))")
                }
            } catch {
                addEvent("SET \(label): error \(error)")
            }
        }
    }

    // MARK: - Ride mode + PIN

    func setRideMode(_ on: Bool) {
        rideMode = on
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }

    var hasPin: Bool { UserDefaults.standard.string(forKey: pinKey) != nil }

    func setPin(_ pin: String?) {
        if let pin = pin, !pin.isEmpty {
            UserDefaults.standard.set(sha256Hex(pin), forKey: pinKey)
        } else {
            UserDefaults.standard.removeObject(forKey: pinKey)
        }
    }

    func verifyPin(_ pin: String) -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: pinKey) else { return true }
        return stored == sha256Hex(pin)
    }

    private func sha256Hex(_ s: String) -> String {
        Bytes.hex(sha256(Array(s.utf8)))
    }

    private func sleep(_ ms: Int) async { try? await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
}
