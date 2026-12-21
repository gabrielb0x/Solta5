import Combine
import Foundation
import Solta5Core
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// What the app last knew about a scooter, so it still has something useful to
/// show (battery, odometer, ride history) while the scooter is off or out of range.
struct ScooterSnapshot: Codable, Equatable {
    var battery: Double?
    var estimatedRangeKm: Double?
    var odometer: Double?
    var imperial = false
    var firmware: String?
    var rides: [RideRecord] = []
    var updated = Date()
}

struct ScooterProfile: Codable, Identifiable, Equatable {
    var id: String        // peripheral.identifier UUID string
    var name: String
    var ltmkHex: String
    var mac: String?
    var did: String?
    var snapshot: ScooterSnapshot?
    var tirePressures: TirePressureReading? = nil
}

struct TirePressureReading: Codable, Equatable {
    let frontBar: Double?
    let rearBar: Double?
    let measuredAt: Date
}

struct EventLine: Identifiable, Equatable {
    let id: Int
    let time: String
    let message: String
}

/// Hardware identity read from the BLE chip's info channel (no login needed).
struct DeviceInfo: Equatable {
    var chip: String?
    var bleVersion: String?
    var mcuVersion: String?
    var isEmpty: Bool { chip == nil && bleVersion == nil && mcuVersion == nil }
}

/// One result from the developer raw-property explorer (read-only).
struct ProbeReading: Identifiable, Equatable {
    let id: Int
    let time: String
    let key: String
    let label: String
    let type: String
    let status: Int
    let rawHex: String
    let text: String
}

/// Where the Xiaomi identity check (2FA) stands.
struct VerificationState: Equatable {
    enum Status: Equatable {
        case sending
        case sent
        case captcha(Data)
        case failed(String)
    }
    var challenge: XiaomiCloud.TwoFactorChallenge
    var method: XiaomiCloud.TwoFactorMethod
    var status: Status
}

struct LoginCaptcha: Equatable {
    let image: Data
    let wrongAnswer: Bool
}

enum AppTab: Hashable {
    case home, scooter, trips, settings
}

enum TripsSection: Hashable {
    case trips, performance
}

@MainActor
final class AppModel: ObservableObject {
    enum Phase: Equatable { case idle, connecting, login, ready, error }

    static let modeKey = "1.1"
    static let lockKey = "2.2"
    static let cruiseKey = "2.3"
    static let tailLightKey = "2.4"
    static let speedKey = "2.1"
    static let movingKey = "2.7"
    // Rated energy of the Scooter 5 Pro pack T2336-BD4A (Xiaomi specifications).
    private static let batteryCapacityWh = 477.0

    // Navigation
    @Published var tab: AppTab = .home
    @Published var tripsSection: TripsSection = .trips
    @Published private(set) var tripsNavigationReset = 0

    func showTrips() {
        tripsSection = .trips
        tripsNavigationReset &+= 1
        tab = .trips
    }

    // Cloud
    let cloud = XiaomiCloud()
    @Published var cloudLoggedIn = false
    @Published var cloudBusy = false
    @Published var cloudDevices: [XiaomiCloud.CloudDevice] = []
    @Published var loginCaptcha: LoginCaptcha?
    @Published var verification: VerificationState?
    @Published var qr: XiaomiCloud.QrLogin?
    @Published var qrImage: Data?
    @Published var loginLog: [String] = []

    // BLE / session
    let ble = BLEManager()
    @Published var phase: Phase = .idle
    @Published var statusMessage = ""
    let liveTelemetry = LiveScooterTelemetry()
    private let liveActivityController = LiveActivityController()
    private var liveActivityPreferences = ScooterActivityPreferences()
    private var liveActivityAccent: ScooterActivityColor?
    private var liveActivitySessionID: UUID?
    private var liveActivityReadAt: [String: TimeInterval] = [:]
    @Published private(set) var rangeEstimate: RideRangeEstimator.Estimate?
    var estimatedRange: Double? { rangeEstimate.map { $0.kilometers * unitMult } }
    var remainingBatteryCapacityMah: Double? { phase == .ready ? num("1.3") : nil }
    let rideArchive = RideArchiveController(directory: URL.applicationSupportDirectory
        .appending(path: "Solta5", directoryHint: .isDirectory)
        .appending(path: "Rides", directoryHint: .isDirectory))
    var performanceHistory: PerformanceHistory { liveTelemetry.performanceHistory }
    @Published private var storedProperties: [String: FormattedProperty] = [:]
    var properties: [String: FormattedProperty] {
        storedProperties.merging(liveTelemetry.latestProperties) { _, live in live }
    }
    @Published var events: [EventLine] = []
    @Published var rideMode = false
    @Published var errorText: String?
    @Published var notice: String?
    @Published var busyKeys: Set<String> = []
    @Published var controlMessage: String?
    @Published private(set) var connectionLockRequest: Int?
    @Published private(set) var tireReminderError: String?
    var tireReminderBusy: Bool { tireReminderWork != nil }
    var tireMaintenance: TireMaintenance? {
        guard phase == .ready, tcodes[TireMaintenance.propertyKey] == TireMaintenance.typeCode else { return nil }
        return Catalog.tireMaintenance(storedProperties[TireMaintenance.propertyKey]?.raw)
    }
    var tireReminderUnavailable: Bool {
        phase == .ready && storedProperties[TireMaintenance.propertyKey] != nil && tireMaintenance == nil
    }
    /// Values sent to the scooter and not yet confirmed — shown right away so controls feel instant.
    @Published private(set) var pendingValues: [String: Int] = [:]
    /// The scooter reports miles (3.5 = 0); distances and speeds are already converted.
    @Published private(set) var imperial = false

    // Settings
    @Published var autoConnect: Bool { didSet { UserDefaults.standard.set(autoConnect, forKey: AppModel.autoConnectKey) } }
    @Published var autoCruise: Bool { didSet { UserDefaults.standard.set(autoCruise, forKey: AppModel.autoCruiseKey) } }
    @Published var autoLockRequest: Bool {
        didSet {
            UserDefaults.standard.set(autoLockRequest, forKey: Self.autoLockRequestKey)
            if autoLockRequest { autoUnlockProfileID = nil }
            if !autoLockRequest { cancelConnectionLockRequest() }
        }
    }
    @Published private(set) var autoUnlockProfileID: String? {
        didSet { UserDefaults.standard.set(autoUnlockProfileID, forKey: Self.autoUnlockProfileKey) }
    }
    /// Opt-in developer tools: raw property explorer + experimental writes.
    @Published var developerMode: Bool { didSet { UserDefaults.standard.set(developerMode, forKey: AppModel.developerModeKey) } }
    /// Apply the scooter's own change-pushes between polls (faster live updates).
    @Published var livePush: Bool { didSet { UserDefaults.standard.set(livePush, forKey: AppModel.livePushKey) } }
    @Published var backgroundReadings: Bool {
        didSet { UserDefaults.standard.set(backgroundReadings, forKey: AppModel.backgroundReadingsKey) }
    }
    @Published var autoRideCapture: Bool {
        didSet {
            guard oldValue != autoRideCapture else { return }
            UserDefaults.standard.set(autoRideCapture, forKey: Self.autoRideCaptureKey)
            if !autoRideCapture { closeRideCapture() }
        }
    }
    /// Read-only results from the developer raw-property explorer, newest first.
    @Published private(set) var probeLog: [ProbeReading] = []
    /// BLE chip model + firmware, read from the info channel at connect.
    @Published private(set) var deviceInfo: DeviceInfo?

    // Profiles + pending key
    @Published var profiles: [ScooterProfile] = []
    @Published var currentProfile: ScooterProfile?
    @Published var pendingLtmkHex: String?
    @Published var pendingDeviceName: String?
    @Published private(set) var pendingMac: String?
    /// Set when a cloud device needs the Mi Home sharing PIN; drives the PIN prompt.
    @Published var pinRequiredDevice: XiaomiCloud.CloudDevice?
    private var pendingDid: String?

    private var spec: SpecClient?
    private var pollTask: Task<Void, Never>?
    private var telemetryExpiryTask: Task<Void, Never>?
    private var telemetrySchedule: TelemetrySchedule?
    private var generation = 0
    private var unitMult = 1.0
    private var eventSeq = 0
    private var pendingSets: [(key: String, typeCode: Int, value: Int)] = []
    private var offeredConnectionLockGeneration: Int?
    private var confirmedConnectionLockUntil: TimeInterval?
    private struct TireReminderChange {
        let payload: [UInt8]
        let intervalDays: Int
        let enabled: Bool
        let restartsClock: Bool

        func matches(_ reminder: TireMaintenance) -> Bool {
            guard reminder.intervalDays == intervalDays, reminder.reminderOn == enabled else { return false }
            return !restartsClock || reminder.remainingDays == intervalDays
        }
    }
    private enum TireReminderWork {
        case write(TireReminderChange)
        case confirm(TireReminderChange, due: TimeInterval, deadline: TimeInterval)
    }
    @Published private var tireReminderWork: TireReminderWork?
    private var pendingReadbacks: [String: (due: TimeInterval, canRetry: Bool)] = [:]
    /// Ad-hoc reads queued by the developer explorer, served by the poll loop.
    private var pendingProbes: [(Int, Int)] = []
    /// Ad-hoc actions (op=5) queued by the developer explorer.
    private var pendingActions: [(Int, Int)] = []
    private var probeSeq = 0
    /// Spec type each property reported on read — SETs reuse it.
    private var tcodes: [String: Int] = [:]
    private var refreshAll = false

    private var snapshotDirty = false
    private var lastSnapshotSave = Date.distantPast
    private var rangeEstimator = RideRangeEstimator()
    private var lastRangeRefresh: TimeInterval?
    private var lastRangeCharge: TimeInterval?
    private var lastRangePower: TimeInterval?
    private var lastRangeDistance: TimeInterval?
    private var lastRangeMotion: (moving: Bool, at: TimeInterval)?
    private var rangeIsCharging = false
    private var interruptedRange: (id: UUID, at: TimeInterval)?
    private var setupInProgress = false
    private var sceneIsActive = true
    private var isInBackground = false
    private var lastAuthenticatedPeripheralID: UUID?
    private var recordingPeripheralID: UUID?
    private var rideMotion = RideCaptureMotion()
    private var ridePreRoll: [(uptime: TimeInterval, sample: RideTelemetrySample)] = []
    private var rideLinkLostAt: (uptime: TimeInterval, date: Date)?
    private var rideLinkTimeout: Task<Void, Never>?
    #if canImport(UIKit)
    private var archiveFlushTask: UIBackgroundTaskIdentifier = .invalid
    private var archiveFlushGeneration = 0
    #endif

    private var autoConnectSuppressed = false
    private var autoConnectAttempts: [UUID: (count: Int, last: Date)] = [:]

    private let profilesKey = "solta5.profiles"
    private let sessionKey = "solta5.micloud.session"
    private let pinKey = "solta5.pin.sha256"
    private static let autoConnectKey = "solta5.autoConnect"
    private static let autoCruiseKey = "solta5.autoCruise"
    private static let autoLockRequestKey = "solta5.autoLockRequest"
    private static let autoUnlockProfileKey = "solta5.autoUnlockProfileID"
    private static let developerModeKey = "solta5.developerMode"
    private static let livePushKey = "solta5.livePush"
    private static let backgroundReadingsKey = "solta5.backgroundReadings"
    private static let autoRideCaptureKey = "solta5.autoRideCapture"
    private static let rideLinkGrace: TimeInterval = 20

    /// Fields to populate first in the slower rotation.
    private static let priorityKeys: [(Int, Int)] = [
        (1, 7), (1, 1), (2, 3), (2, 2), (2, 4), (1, 8), (2, 7), (2, 6), (2, 8), (1, 9),
        (TireMaintenance.serviceID, TireMaintenance.propertyID),
    ]

    private var cancellables = Set<AnyCancellable>()

    init() {
        let defaults = UserDefaults.standard
        autoConnect = defaults.object(forKey: AppModel.autoConnectKey) as? Bool ?? true
        autoCruise = defaults.object(forKey: AppModel.autoCruiseKey) as? Bool ?? false
        autoLockRequest = defaults.bool(forKey: Self.autoLockRequestKey)
        autoUnlockProfileID = defaults.string(forKey: Self.autoUnlockProfileKey)
        developerMode = defaults.object(forKey: AppModel.developerModeKey) as? Bool ?? false
        livePush = defaults.object(forKey: AppModel.livePushKey) as? Bool ?? true
        backgroundReadings = defaults.object(forKey: AppModel.backgroundReadingsKey) as? Bool ?? true
        autoRideCapture = defaults.object(forKey: AppModel.autoRideCaptureKey) as? Bool ?? true
        loadProfiles()
        if hasPin || autoLockRequest || !profiles.contains(where: { $0.id == autoUnlockProfileID }) {
            autoUnlockProfileID = nil
        }
        restoreCloudSession()
        cloud.onLog = { [weak self] line in
            Task { @MainActor in self?.appendLoginLog(line) }
        }
        // BLEManager is a nested ObservableObject — forward its changes so views
        // observing AppModel update when scan results / Bluetooth state change.
        ble.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.objectWillChange.send() }
            .store(in: &cancellables)
        // @Published emits in willSet, so use the emitted list rather than re-reading it.
        ble.$discovered
            .receive(on: RunLoop.main)
            .sink { [weak self] list in self?.considerAutoConnect(list) }
            .store(in: &cancellables)
        ble.linkLost
            .receive(on: RunLoop.main)
            .sink { [weak self] id in self?.handleLinkLost(id) }
            .store(in: &cancellables)
        ble.$poweredOn
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] poweredOn in
                if poweredOn { self?.requestBackgroundReconnect() }
            }
            .store(in: &cancellables)
    }

    // MARK: - Events / status

    private static let clock: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()

    private func addEvent(_ message: String) {
        eventSeq += 1
        events.append(EventLine(id: eventSeq, time: AppModel.clock.string(from: Date()), message: message))
        if events.count > 300 { events.removeFirst(events.count - 300) }
    }

    private func appendLoginLog(_ line: String) {
        loginLog.append("\(AppModel.clock.string(from: Date()))  \(line)")
        if loginLog.count > 60 { loginLog.removeFirst(loginLog.count - 60) }
    }

    private func setStatus(_ phase: Phase, _ message: String) {
        self.phase = phase
        statusMessage = message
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
        cloud.logout()
        cloudLoggedIn = false
        cloudDevices = []
        cancelLogin()
    }

    // MARK: - Cloud login

    private func describe(_ error: Error) -> String {
        if let e = error as? XiaomiCloud.CloudError { return e.description.prefix(1).uppercased() + e.description.dropFirst() }
        if let e = error as? URLError {
            switch e.code {
            case .notConnectedToInternet, .networkConnectionLost: return L10n.text("No internet connection.")
            case .timedOut: return L10n.text("Xiaomi did not answer in time — try again.")
            default: return e.localizedDescription
            }
        }
        return "\(error)"
    }

    /// Password sign-in. Pass `captcha` when answering the captcha Xiaomi asked for.
    func loginPassword(username: String, password: String, captcha: String? = nil) async {
        cloudBusy = true; errorText = nil
        if captcha == nil { loginLog = [] }
        defer { cloudBusy = false }
        do {
            let result = try await cloud.loginPassword(username: username.trimmingCharacters(in: .whitespaces),
                                                       password: password, captcha: captcha)
            switch result {
            case .loggedIn:
                await finishCloudLogin()
            case .captcha(let image, let wrong):
                loginCaptcha = LoginCaptcha(image: image, wrongAnswer: wrong)
            case .verificationRequired(let challenge):
                loginCaptcha = nil
                let method = challenge.methods.first ?? .phone
                verification = VerificationState(challenge: challenge, method: method, status: .sending)
                await sendVerificationCode(method: method)
            }
        } catch {
            errorText = describe(error)
        }
    }

    /// Ask Xiaomi to (re)send the identity-check code by SMS or email.
    func sendVerificationCode(method: XiaomiCloud.TwoFactorMethod, captcha: String? = nil) async {
        guard var v = verification else { return }
        v.method = method
        v.status = .sending
        verification = v
        errorText = nil
        do {
            switch try await cloud.sendVerificationCode(method: method, captcha: captcha) {
            case .sent: v.status = .sent
            case .captcha(let image): v.status = .captcha(image)
            case .failed(let message): v.status = .failed(message)
            }
        } catch {
            v.status = .failed(describe(error))
        }
        if verification != nil { verification = v }
    }

    func verifyCode(_ code: String) async {
        cloudBusy = true; errorText = nil
        defer { cloudBusy = false }
        do {
            try await cloud.verifyCode(code)
            await finishCloudLogin()
        } catch {
            errorText = describe(error)
        }
    }

    func cancelLogin() {
        verification = nil
        loginCaptcha = nil
        qr = nil
        qrImage = nil
        errorText = nil
    }

    func startQR() async {
        cloudBusy = true; errorText = nil; qrImage = nil
        defer { cloudBusy = false }
        do {
            let q = try await cloud.qrStart()
            qr = q
            qrImage = try? await cloud.qrImageData(q.imageURL)
        } catch {
            errorText = describe(error)
        }
    }

    func waitForQRScan() async {
        guard let q = qr else { return }
        do {
            try await cloud.qrWaitForScan(q)
            await finishCloudLogin()
        } catch is CancellationError {
            // sheet closed or a new QR was requested
        } catch {
            if qr == q { errorText = describe(error); qr = nil }
        }
    }

    private func finishCloudLogin() async {
        persistCloudSession()
        verification = nil
        loginCaptcha = nil
        qr = nil
        qrImage = nil
        cloudLoggedIn = cloud.isLoggedIn
        addEvent("Signed in to Xiaomi")
        // Let the sign-in sheet close first, so a sharing-PIN prompt can be presented.
        try? await Task.sleep(nanoseconds: 700_000_000)
        await loadDevices(autoPick: true)
    }

    // MARK: - Cloud devices + LTMK

    func loadDevices(autoPick: Bool = false) async {
        cloudBusy = true; errorText = nil
        do {
            cloudDevices = try await cloud.listDevices()
            if cloudDevices.isEmpty { errorText = L10n.text("No devices found on this Xiaomi account.") }
        } catch {
            errorText = describe(error)
        }
        cloudBusy = false
        // One scooter on the account: fetch its key straight away.
        let scooters = cloudDevices.filter { $0.isScooter }
        if autoPick, scooters.count == 1, pendingLtmkHex == nil, profiles.isEmpty {
            await selectCloudDevice(scooters[0])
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
            pendingMac = device.mac.flatMap { MiBeacon.normalizeMac($0) }
            pinRequiredDevice = nil
            addEvent("Loaded key for \(device.name)")
            autoConnectSuppressed = false
            considerAutoConnect()
        } catch XiaomiCloud.CloudError.pinRequired {
            // Ask for the Mi Home sharing PIN, then retry with it.
            if pincode != nil {
                errorText = L10n.text("That sharing PIN didn't work — check it in Mi Home and try again.")
            }
            pinRequiredDevice = device
        } catch {
            errorText = describe(error)
        }
    }

    func setManualLtmk(hex: String, name: String) {
        pendingLtmkHex = hex.lowercased().filter { $0.isHexDigit }
        pendingDeviceName = name
        pendingDid = nil; pendingMac = nil
    }

    /// The key fetched for `device` is waiting for its scooter.
    func isPendingKey(for device: XiaomiCloud.CloudDevice) -> Bool {
        pendingLtmkHex != nil && pendingDid == device.did
    }

    /// A saved scooter already uses this cloud device.
    func hasProfile(for device: XiaomiCloud.CloudDevice) -> Bool {
        let mac = device.mac.flatMap { MiBeacon.normalizeMac($0) }
        return profiles.contains { p in
            (p.did != nil && p.did == device.did) || (mac != nil && p.mac.flatMap { MiBeacon.normalizeMac($0) } == mac)
        }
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

    /// The scooter the app is about: the connected one, else the last used, else the first saved.
    var activeProfile: ScooterProfile? { currentProfile ?? profiles.first }

    /// Saved profile for a nearby device: same peripheral id, or same MAC from its MiBeacon.
    func profile(for device: DiscoveredScooter) -> ScooterProfile? {
        if let p = profiles.first(where: { $0.id == device.id.uuidString }) { return p }
        guard let mac = device.mac else { return nil }
        return profiles.first(where: { $0.mac.flatMap { MiBeacon.normalizeMac($0) } == mac })
    }

    /// The nearby device the pending cloud key belongs to (matched by MAC).
    func isPendingKeyTarget(_ device: DiscoveredScooter) -> Bool {
        guard pendingLtmkHex != nil, let mac = pendingMac else { return false }
        return device.mac == mac
    }

    /// The saved scooter's advertisement, if it is in range.
    func nearbyDevice(for profile: ScooterProfile) -> DiscoveredScooter? {
        ble.discovered.first { self.profile(for: $0)?.id == profile.id }
    }

    /// Nearby devices: yours first, then other Scooter 5 Pros, then other Xiaomi gear.
    var nearbySorted: [DiscoveredScooter] {
        func rank(_ d: DiscoveredScooter) -> Int {
            if profile(for: d) != nil || isPendingKeyTarget(d) { return 0 }
            return d.isScooter5Pro ? 1 : 2
        }
        return ble.discovered.sorted { a, b in
            let ra = rank(a), rb = rank(b)
            return ra != rb ? ra < rb : a.rssi > b.rssi
        }
    }

    func deleteProfile(_ profile: ScooterProfile) {
        if autoUnlockProfileID == profile.id { autoUnlockProfileID = nil }
        if currentProfile?.id == profile.id, [.connecting, .login, .ready].contains(phase) { disconnect() }
        if lastAuthenticatedPeripheralID?.uuidString == profile.id { lastAuthenticatedPeripheralID = nil }
        profiles.removeAll { $0.id == profile.id }
        saveProfiles()
        if currentProfile?.id == profile.id { currentProfile = nil }
    }

    func renameProfile(_ profile: ScooterProfile, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let idx = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[idx].name = trimmed
        saveProfiles()
        if currentProfile?.id == profile.id { currentProfile = profiles[idx] }
    }

    func updateTirePressures(frontBar: Double?, rearBar: Double?, for profile: ScooterProfile) {
        guard [frontBar, rearBar].compactMap({ $0 }).allSatisfy({ $0.isFinite && $0 >= 0 }),
              let index = profiles.firstIndex(where: {
                  $0.id == profile.id || (profile.mac != nil && $0.mac == profile.mac)
              }) else { return }
        let reading: TirePressureReading? = if frontBar == nil && rearBar == nil {
            nil
        } else {
            TirePressureReading(frontBar: frontBar, rearBar: rearBar, measuredAt: Date())
        }
        profiles[index].tirePressures = reading
        if currentProfile?.id == profiles[index].id ||
            (profile.mac != nil && currentProfile?.mac == profile.mac) {
            currentProfile?.tirePressures = reading
        }
        saveProfiles()
    }

    // MARK: - Connect

    /// The user tapped a nearby device.
    func connect(to device: DiscoveredScooter) async {
        autoConnectSuppressed = false
        if let p = profile(for: device) {
            await connect(profile: p, device: device)
        } else if pendingLtmkHex != nil {
            await connectNew(device: device)
        } else {
            errorText = L10n.text("Sign in to your Xiaomi account (or enter the key manually) so Solta5 can log in to this scooter.")
        }
    }

    /// Connect to a saved scooter if it is in range.
    func connect(profile: ScooterProfile) async {
        guard let device = nearbyDevice(for: profile) else {
            errorText = L10n.format("%@ isn't in range — switch it on and keep it close.", profile.name)
            resumeDiscovery()
            return
        }
        autoConnectSuppressed = false
        await connect(profile: profile, device: device)
    }

    /// Bind a scanned peripheral to the pending LTMK (new profile) then connect.
    private func connectNew(device: DiscoveredScooter) async {
        guard let hex = pendingLtmkHex, Bytes.fromHex(hex)?.count == 32 else {
            errorText = L10n.text("The scooter key is missing or invalid — load it from your account again.")
            return
        }
        let profile = ScooterProfile(id: device.id.uuidString,
                                     name: pendingDeviceName ?? L10n.text("My scooter"),
                                     ltmkHex: hex, mac: pendingMac ?? device.mac, did: pendingDid)
        await connect(profile: profile, device: device)
    }

    private func connect(profile: ScooterProfile, device: DiscoveredScooter) async {
        guard !setupInProgress, phase == .idle || phase == .error else { return }
        if isInBackground, backgroundReconnectID != device.id { return }
        guard let ltmk = Bytes.fromHex(profile.ltmkHex), ltmk.count == 32 else {
            errorText = L10n.text("Invalid key for this scooter."); return
        }
        setupInProgress = true
        defer {
            setupInProgress = false
            resumeDiscovery()
            if phase == .idle, !autoConnectSuppressed {
                if isInBackground {
                    requestBackgroundReconnect()
                } else {
                    considerAutoConnect()
                }
            }
        }
        if rideArchive.sessionOpen, recordingPeripheralID != device.id { closeRideCapture() }
        resetRangeSession(connectingTo: device.id)
        var profile = profile
        profile.id = device.id.uuidString             // the peripheral id can change (new phone, reset)
        if profile.mac == nil { profile.mac = device.mac }
        currentProfile = profile
        storedProperties = [:]
        liveTelemetry.reset()
        imperial = profile.snapshot?.imperial ?? false
        unitMult = Catalog.unitMultiplier(imperial ? 0 : 1)
        snapshotDirty = false
        lastSnapshotSave = .distantPast
        tcodes = [:]
        pendingValues = [:]
        deviceInfo = nil
        errorText = nil
        notice = nil
        controlMessage = nil
        tireReminderError = nil
        setStatus(.connecting, L10n.format("Connecting to %@…", profile.name))
        let connectionGeneration = generation
        do {
            try await ble.connectAndPrepare(id: device.id)
            guard alive(connectionGeneration) else { return }
            let t = Transport(link: ble)
            let info = await readDeviceInfo(t, generation: connectionGeneration)
            guard alive(connectionGeneration) else { return }
            deviceInfo = info
            // Surface the secure-login handshake steps in the Activity log, so a
            // connection failure (e.g. "Stage A: device public key not received")
            // can be diagnosed from the device.
            t.onLog = { [weak self] msg in Task { @MainActor in self?.addEvent(msg) } }
            setStatus(.login, L10n.text("Secure login…"))
            let sk = try await LoginFlow.login(t, ltmk32: ltmk)
            guard alive(connectionGeneration) else { return }
            // SINGLE receive is verified in the 0015 firmware. Core Bluetooth may still limit the write to 20 bytes.
            let compactReadLimit = info?.bleVersion == "2.7.0_0015"
                ? await ble.maximumUnacknowledgedWriteLength(sid: Spec.chWrite) : 0
            guard alive(connectionGeneration) else { return }
            let client = SpecClient(transport: t, sessionKey: sk, compactReadLimit: compactReadLimit)
            spec = client
            // Save the profile only once the key is proven by a successful login.
            if let idx = profiles.firstIndex(where: { $0.id == profile.id || ($0.mac != nil && $0.mac == profile.mac) }) {
                profile.snapshot = profile.snapshot ?? profiles[idx].snapshot
                profile.tirePressures = profiles[idx].tirePressures
                profiles[idx] = profile
            } else {
                profiles.append(profile)
            }
            currentProfile = profile
            saveProfiles()
            if let selectedID = autoUnlockProfileID, !profiles.contains(where: { $0.id == selectedID }) {
                autoUnlockProfileID = nil
            }
            if pendingLtmkHex == profile.ltmkHex { pendingLtmkHex = nil; pendingDeviceName = nil; pendingMac = nil; pendingDid = nil }
            lastAuthenticatedPeripheralID = device.id
            autoConnectAttempts[device.id] = nil
            setStatus(.ready, L10n.text("Connected"))
            expireDisconnectedRide()
            clearRideLinkTimeout()
            rideMotion = RideCaptureMotion()
            ridePreRoll.removeAll(keepingCapacity: true)
            rideArchive.setLinkReady(recordingPeripheralID == device.id)
            addEvent("Connected to \(profile.name)")
            startPolling(client)
        } catch {
            guard alive(connectionGeneration) else { return }
            ble.disconnect()
            spec = nil
            let message: String
            if let loginError = error as? LoginFlow.LoginError, case .rejected = loginError {
                message = L10n.text("The scooter refused the key. Load it again from your Xiaomi account.")
            } else {
                message = "\(error)".prefix(1).uppercased() + "\(error)".dropFirst()
            }
            setStatus(.error, message)
            errorText = message
            addEvent("Connect failed: \(error)")
            resumeDiscovery()
            scheduleAutoConnectRetry()
        }
    }

    func disconnect() {
        autoConnectSuppressed = true      // don't jump straight back in after a manual disconnect
        lastAuthenticatedPeripheralID = nil
        closeRideCapture()
        rideMotion = RideCaptureMotion()
        tearDownSession()
        interruptedRange = nil
        ble.disconnect()
        setStatus(.idle, "")
        resumeDiscovery()
    }

    private func tearDownSession() {
        liveActivitySessionID = nil
        liveActivityReadAt.removeAll()
        liveActivityController.end()
        cancelConnectionLockRequest()
        rideArchive.setLinkReady(false)
        saveSnapshot(force: true)
        let now = ProcessInfo.processInfo.systemUptime
        performanceHistory.finish(at: now)
        if phase == .ready, let id = currentProfile.flatMap({ UUID(uuidString: $0.id) }) {
            interruptedRange = (id, now)
            rangeEstimator.recordPower(watts: nil, isCharging: false, at: now)
        }
        rangeEstimate = nil
        generation += 1
        pollTask?.cancel()
        pollTask = nil
        telemetryExpiryTask?.cancel()
        telemetryExpiryTask = nil
        telemetrySchedule = nil
        spec = nil
        liveTelemetry.reset()
        pendingSets.removeAll()
        tireReminderWork = nil
        tireReminderError = nil
        pendingReadbacks.removeAll()
        pendingProbes.removeAll()
        pendingActions.removeAll()
        pendingValues.removeAll()
        busyKeys.removeAll()
        setRideMode(false)
    }

    /// The scooter dropped the link (switched off, out of range, Bluetooth off).
    private func handleLinkLost(_ id: UUID) {
        guard [.connecting, .login, .ready].contains(phase), id.uuidString == currentProfile?.id else { return }
        tearDownSession()
        ridePreRoll.removeAll(keepingCapacity: true)
        if rideArchive.sessionOpen, rideLinkLostAt == nil {
            rideLinkLostAt = (ProcessInfo.processInfo.systemUptime, Date())
            rideLinkTimeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(Self.rideLinkGrace)) } catch { return }
                self?.expireDisconnectedRide()
            }
        }
        setStatus(.idle, "")
        notice = L10n.format("Connection to %@ lost — reconnecting when it's back in range.",
                             currentProfile?.name ?? L10n.text("the scooter"))
        addEvent("Connection lost")
        resumeDiscovery()
        requestBackgroundReconnect()
    }

    // MARK: - Recording and scene lifecycle

    func setSceneActivity(_ scenePhase: ScenePhase) {
        if scenePhase != .active { cancelConnectionLockRequest() }
        ble.setRSSIMonitoring(scenePhase == .active && phase == .ready)
        switch scenePhase {
        case .active:
            sceneIsActive = true
            isInBackground = false
            expireDisconnectedRide()
            finishStationaryRide(at: ProcessInfo.processInfo.systemUptime)
            rideArchive.refresh()
            resumeDiscovery()
        case .background:
            sceneIsActive = false
            isInBackground = true
            flushRideForBackground()
            resumeDiscovery()
            requestBackgroundReconnect()
        case .inactive:
            sceneIsActive = false
        @unknown default:
            break
        }
        if phase == .ready {
            liveTelemetry.expire(unitMultiplier: unitMult)
            refreshRangeEstimate(at: ProcessInfo.processInfo.systemUptime)
        }
        refreshLiveActivity()
    }

    private func flushRideForBackground() {
        #if canImport(UIKit)
        if archiveFlushTask == .invalid && (rideArchive.sessionOpen || rideArchive.recordingState == .saving) {
            archiveFlushGeneration += 1
            let generation = archiveFlushGeneration
            archiveFlushTask = UIApplication.shared.beginBackgroundTask(withName: "Save scooter readings") { [weak self] in
                self?.finishArchiveFlush(generation)
            }
            rideArchive.checkpoint { [weak self] in self?.finishArchiveFlush(generation) }
            return
        }
        #endif
        rideArchive.checkpoint()
    }

    #if canImport(UIKit)
    private func finishArchiveFlush(_ generation: Int) {
        guard generation == archiveFlushGeneration, archiveFlushTask != .invalid else { return }
        let task = archiveFlushTask
        archiveFlushTask = .invalid
        UIApplication.shared.endBackgroundTask(task)
    }
    #endif

    func startRideRecording() {
        guard !autoRideCapture, !isInBackground else { return }
        openRideCapture(now: Date(), preRoll: [])
    }

    func finishAutomaticRide() {
        rideMotion.finishByRequest()
        closeRideCapture()
    }

    private func openRideCapture(now: Date, preRoll: [RideTelemetrySample]) {
        guard phase == .ready, let id = currentProfile.flatMap({ UUID(uuidString: $0.id) }),
              rideArchive.start(at: preRoll.first?.recordedAt ?? now, preRoll: preRoll) else { return }
        recordingPeripheralID = id
        ridePreRoll.removeAll(keepingCapacity: true)
    }

    private func closeRideCapture(at date: Date = Date()) {
        rideArchive.stop(at: date)
        recordingPeripheralID = nil
        ridePreRoll.removeAll(keepingCapacity: true)
        clearRideLinkTimeout()
        if isInBackground { resumeDiscovery() }
    }

    private func finishStationaryRide(at uptime: TimeInterval) {
        if rideArchive.sessionOpen, rideMotion.shouldFinish(at: uptime) { closeRideCapture() }
    }

    private func expireDisconnectedRide() {
        guard let loss = rideLinkLostAt,
              ProcessInfo.processInfo.systemUptime - loss.uptime >= Self.rideLinkGrace else { return }
        closeRideCapture(at: loss.date)
    }

    private func clearRideLinkTimeout() {
        rideLinkTimeout?.cancel()
        rideLinkTimeout = nil
        rideLinkLostAt = nil
    }

    private func resumeDiscovery() {
        guard phase == .idle || phase == .error else { return }
        if !isInBackground || backgroundReconnectID != nil {
            ble.startScan(whileBackgrounded: isInBackground)
        } else {
            ble.stopScan()
        }
    }

    /// Only resume a ride or a link this app process has already authenticated.
    private var backgroundReconnectID: UUID? {
        guard autoConnect, !autoConnectSuppressed else { return nil }
        if rideArchive.sessionOpen { return recordingPeripheralID }
        return backgroundReadings ? lastAuthenticatedPeripheralID : nil
    }

    private func requestBackgroundReconnect() {
        guard isInBackground, backgroundReconnectID != nil else { return }
        Task { [weak self] in await self?.reconnectBackgroundScooter() }
    }

    /// Core Bluetooth can reconnect to a known peripheral before a scan reports its advertisement.
    private func reconnectBackgroundScooter() async {
        guard !setupInProgress, isInBackground, ble.poweredOn,
              phase == .idle || phase == .error, let id = backgroundReconnectID,
              let profile = profiles.first(where: { $0.id == id.uuidString }) else { return }
        let now = Date()
        let attempts = autoConnectAttempts[id]
        if let attempts, attempts.count >= 3 || now.timeIntervalSince(attempts.last) < 15 { return }
        autoConnectAttempts[id] = ((attempts?.count ?? 0) + 1, now)
        let device = DiscoveredScooter(id: id, name: profile.name, rssi: -100, mac: profile.mac, productId: nil)
        await connect(profile: profile, device: device)
    }

    // MARK: - Auto-connect

    private func considerAutoConnect(_ list: [DiscoveredScooter]? = nil) {
        guard !setupInProgress, autoConnect, !autoConnectSuppressed, phase == .idle || phase == .error else { return }
        let restrictedID = isInBackground ? backgroundReconnectID : recordingPeripheralID
        let restrictConnection = isInBackground || rideArchive.sessionOpen
        let now = Date()
        for device in list ?? ble.discovered {
            if restrictConnection, device.id != restrictedID { continue }
            let attempts = autoConnectAttempts[device.id]
            if let a = attempts, a.count >= 3 || now.timeIntervalSince(a.last) < 15 { continue }
            let target: ScooterProfile?
            if let p = profile(for: device) {
                target = p
            } else if isPendingKeyTarget(device) {
                target = nil
            } else {
                continue
            }
            autoConnectAttempts[device.id] = ((attempts?.count ?? 0) + 1, now)
            Task {
                if let p = target { await connect(profile: p, device: device) } else { await connectNew(device: device) }
            }
            return
        }
    }

    private func scheduleAutoConnectRetry() {
        Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 16_000_000_000) } catch { return }
            guard let self else { return }
            if self.isInBackground {
                await self.reconnectBackgroundScooter()
            } else {
                self.considerAutoConnect()
            }
        }
    }

    // MARK: - Polling

    private func startPolling(_ client: SpecClient) {
        liveActivitySessionID = UUID()
        liveActivityReadAt.removeAll()
        ble.setRSSIMonitoring(sceneIsActive && !isInBackground)
        pollTask?.cancel()
        generation += 1
        let gen = generation
        telemetrySchedule = nil
        performanceHistory.begin(at: ProcessInfo.processInfo.systemUptime)
        client.onPush = { [weak self, weak client] objects in
            guard let self, let client, client === self.spec, self.alive(gen) else { return }
            self.handleReports(objects)
        }
        pollTask = Task { [weak self] in await self?.pollLoop(client, gen) }
        telemetryExpiryTask?.cancel()
        telemetryExpiryTask = Task { [weak self] in
            while !Task.isCancelled {
                let delay: UInt64 = self?.isInBackground == true ? 1_000_000_000 : 250_000_000
                try? await Task.sleep(nanoseconds: delay)
                guard let self, self.alive(gen) else { return }
                self.liveTelemetry.expire(unitMultiplier: self.unitMult)
                self.refreshRangeEstimate(at: ProcessInfo.processInfo.systemUptime)
                self.refreshLiveActivity()
            }
        }
    }

    private func alive(_ gen: Int) -> Bool { !Task.isCancelled && gen == generation }

    private static func unique(_ lists: [(Int, Int)]...) -> [(Int, Int)] {
        var seen = Set<String>()
        var out = [(Int, Int)]()
        for list in lists {
            for (s, p) in list {
                if seen.insert("\(s).\(p)").inserted { out.append((s, p)) }
            }
        }
        return out
    }

    private enum PollPlan: Equatable { case foreground, backgroundReadings, backgroundRecording }

    private var currentPollPlan: PollPlan? {
        guard isInBackground else { return .foreground }
        if rideArchive.sessionOpen { return .backgroundRecording }
        return backgroundReadings ? .backgroundReadings : nil
    }

    private static func makeTelemetrySchedule(for plan: PollPlan) -> TelemetrySchedule {
        typealias Target = TelemetrySchedule.Target
        if plan == .backgroundReadings {
            // Keep the dashboard fresh when iOS wakes this connection, with fewer reads than an active ride.
            return TelemetrySchedule(priority: [
                Target(siid: 2, piid: 1, interval: 1.5), Target(siid: 1, piid: 6, interval: 1.5),
                Target(siid: 1, piid: 5, interval: 2), Target(siid: 1, piid: 4, interval: 2.5),
                Target(siid: 1, piid: 2, interval: 6), Target(siid: 2, piid: 7, interval: 3),
                Target(siid: 3, piid: 10, interval: 6), Target(siid: 2, piid: 6, interval: 2.5),
                Target(siid: 1, piid: 3, interval: 8),
            ], background: [])
        }
        if plan == .backgroundRecording {
            return TelemetrySchedule(priority: [
                Target(siid: 2, piid: 1, interval: 0.6), Target(siid: 1, piid: 6, interval: 0.6),
                Target(siid: 1, piid: 5, interval: 0.9), Target(siid: 1, piid: 4, interval: 1.5),
                Target(siid: 1, piid: 2, interval: 2.5), Target(siid: 2, piid: 7, interval: 1.5),
                Target(siid: 3, piid: 10, interval: 3), Target(siid: 2, piid: 6, interval: 1.5),
            ], background: [
                Target(siid: 1, piid: 9, interval: 4), Target(siid: 2, piid: 8, interval: 4),
                Target(siid: 2, piid: 9, interval: 6), Target(siid: 3, piid: 2, interval: 8),
                Target(siid: 1, piid: 8, interval: 5), Target(siid: 1, piid: 7, interval: 8),
                Target(siid: 1, piid: 3, interval: 6),
                Target(siid: 1, piid: 1, interval: 8),
            ])
        }
        // Firmware copies the live cache roughly every 200 ms. These are request targets, not sensor sample rates.
        let fast = [
            Target(siid: 1, piid: 2, interval: 1.5),
            Target(siid: 1, piid: 3, interval: 4),
            Target(siid: 2, piid: 1, interval: 0.25, rideInterval: 0.20),
            Target(siid: 1, piid: 6, interval: 0.25, rideInterval: 0.20),
            Target(siid: 1, piid: 5, interval: 0.50, rideInterval: 0.35),
            Target(siid: 1, piid: 4, interval: 0.85, rideInterval: 0.70),
            Target(siid: 2, piid: 7, interval: 1.25, rideInterval: 0.85),
            Target(siid: 2, piid: 6, interval: 1.5),
            Target(siid: 3, piid: 10, interval: 2.5),
        ]
        let fastKeys = Set(fast.map(\.key))
        let regular = Self.unique(Self.priorityKeys, Catalog.dynamicSet)
        let regularKeys = Set(regular.map { "\($0.0).\($0.1)" })
        let background = Self.unique(regular, Catalog.staticSet, Catalog.logSet).compactMap { siid, piid -> Target? in
            let key = "\(siid).\(piid)"
            guard !fastKeys.contains(key), key != "3.5" else { return nil }
            let interval: TimeInterval = regularKeys.contains(key) ? 10 : (siid == 6 ? 300 : 60)
            return Target(siid: siid, piid: piid, interval: interval)
        }
        return TelemetrySchedule(priority: fast, background: background)
    }

    private func pollLoop(_ spec: SpecClient, _ gen: Int) async {
        let autoCruiseOnSetup = autoCruise && sceneIsActive
        let offerLockOnSetup = autoLockRequest && sceneIsActive && !rideArchive.sessionOpen
        let autoUnlockOnSetup = canUnlockOnConnection
        var unitsPending = true
        var activePlan: PollPlan?
        while alive(gen) {
            let plan = currentPollPlan
            if activePlan != plan {
                activePlan = plan
                telemetrySchedule = plan.map { Self.makeTelemetrySchedule(for: $0) }
            }
            guard let plan else {
                await listen(spec, milliseconds: 300, generation: gen)
                continue
            }
            if unitsPending {
                unitsPending = false
                await readOne(spec, 3, 5, timeoutMs: 800)
                if autoCruiseOnSetup, plan == .foreground, sceneIsActive, alive(gen) { await applyAutoCruise(spec) }
                if offerLockOnSetup, plan == .foreground, alive(gen) { await offerConnectionLock(spec, generation: gen) }
                if autoUnlockOnSetup, plan == .foreground, alive(gen) { await unlockOnConnection(spec, generation: gen) }
                continue
            }
            if plan == .foreground, sceneIsActive { await applyPendingWork(spec) }
            guard alive(gen) else { return }
            guard plan == currentPollPlan else { continue }

            let now = ProcessInfo.processInfo.systemUptime
            finishStationaryRide(at: now)
            let viewingPerformance = tab == .trips && tripsSection == .performance
            telemetrySchedule?.setRideMode(plan == .foreground && (rideMode || viewingPerformance || rideArchive.sessionOpen), at: now)
            if refreshAll, plan == .foreground {
                refreshAll = false
                telemetrySchedule?.refreshBackground(at: now)
            }
            let idleListenLimit = plan == .foreground ? 40 : 200
            guard let next = telemetrySchedule?.next(at: now, maximumListenMilliseconds: idleListenLimit) else { return }
            switch next {
            case .request(let read):
                let target = read.target
                let result = await readOne(spec, target.siid, target.piid, timeoutMs: read.timeoutMs)
                guard alive(gen) else { return }
                let outcome: TelemetrySchedule.Outcome
                switch result?.text {
                case nil: outcome = .timeout
                case "unavailable", "empty": outcome = .unavailable
                default: outcome = .value
                }
                telemetrySchedule?.finish(read, started: now, finished: ProcessInfo.processInfo.systemUptime, outcome: outcome)
                if result?.num != nil, statusMessage == L10n.text("Connected") { statusMessage = L10n.text("Live") }
            case .listen(let ms):
                await listen(spec, milliseconds: ms, generation: gen)
            }
        }
    }

    private func listen(_ spec: SpecClient, milliseconds: Int, generation: Int) async {
        let objects = (try? await spec.receivePush(timeoutMs: milliseconds)) ?? []
        if alive(generation), !objects.isEmpty { handleReports(objects) }
    }

    /// "Turn cruise control on when connected" setting.
    private func applyAutoCruise(_ spec: SpecClient) async {
        let cur = await readOne(spec, 2, 3)
        guard sceneIsActive, spec === self.spec, !Task.isCancelled else { return }
        guard let n = cur?.num else {
            addEvent("Auto cruise: could not read the cruise state")
            return
        }
        if n != 0 {
            addEvent("Cruise control already on")
            return
        }
        addEvent("Auto cruise: turning cruise control on")
        await performSet(spec, key: AppModel.cruiseKey, typeCode: tcodes[AppModel.cruiseKey] ?? 0, value: 1)
    }

    @discardableResult
    private func readOne(_ spec: SpecClient, _ siid: Int, _ piid: Int, timeoutMs: Int = 1_500) async -> FormattedProperty? {
        do {
            guard let obj = try await spec.get(siid: siid, piid: piid, timeoutMs: timeoutMs) else { return nil }
            guard spec === self.spec else { return nil }
            return store(obj)
        } catch {
            return nil
        }
    }

    /// Format one read/pushed object, store it, and keep units + snapshot in sync.
    @discardableResult
    private func store(_ obj: Spec.ParsedObject) -> FormattedProperty {
        let siid = obj.siid, piid = obj.piid
        let key = "\(siid).\(piid)"
        if obj.status == 0, let t = obj.tcode { tcodes[key] = t }
        if key == "3.5", obj.status == 0 {
            let d = Spec.decodeValue(tcode: obj.tcode, obj.value)
            if case .int(let n) = d {
                let newMultiplier = Catalog.unitMultiplier(Double(n))
                if unitMult != newMultiplier { liveActivityReadAt.removeValue(forKey: "1.9") }
                unitMult = newMultiplier
                liveTelemetry.expire(unitMultiplier: unitMult)
                if imperial != (unitMult != 1.0) { imperial = unitMult != 1.0 }
            }
        }
        var fmt = Catalog.format(siid: siid, piid: piid, tcode: obj.tcode, value: obj.value ?? [], unitMult: unitMult)
        if obj.status != 0 {
            fmt = FormattedProperty(key: fmt.key, siid: fmt.siid, piid: fmt.piid, name: fmt.name, label: fmt.label,
                                    type: fmt.type, secret: fmt.secret, text: "unavailable",
                                    num: nil, rides: fmt.rides, groups: fmt.groups)
        }
        if ["1.2", "1.3", "1.9", "3.2"].contains(key), fmt.num != nil {
            liveActivityReadAt[key] = ProcessInfo.processInfo.systemUptime
        }
        if LiveScooterTelemetry.fastKeys.contains(key) || key == "3.10" || key == Self.movingKey {
            liveTelemetry.record(fmt, unitMultiplier: unitMult)
            recordRideProperty(obj, includeLiveEstimates: true)
            if LiveScooterTelemetry.fastKeys.contains(key) {
                if key == "1.4" || key == "1.5" { recordRangePower(accepted: fmt.num != nil) }
                return fmt
            }
        } else {
            recordRideProperty(obj)
        }
        // A transient error must never replace a previously verified charge reading.
        if key == "1.2", fmt.num == nil, storedProperties[key]?.num != nil { return fmt }
        if storedProperties[key] != fmt {
            storedProperties[key] = fmt
            if ["1.2", "2.6", "4.5"].contains(key) || siid == 6 { snapshotDirty = true }
        }
        recordRangeProperty(fmt)
        if key == Self.movingKey, fmt.num != 0 { cancelConnectionLockRequest() }
        if key == Self.lockKey, fmt.num != 0 { cancelConnectionLockRequest() }
        saveSnapshot()
        return fmt
    }

    // MARK: - Live Activity

    func configureLiveActivity(_ options: AppAppearance) {
        liveActivityPreferences = options.liveActivityPreferences
        let rgb = AppAppearance.Accent.RGB(UIColor(options.accent.color).cgColor) ?? options.accent.rgb
        liveActivityAccent = liveActivityPreferences.useAppAccent
            ? ScooterActivityColor(red: rgb.red, green: rgb.green, blue: rgb.blue) : nil
        refreshLiveActivity()
    }

    private func refreshLiveActivity() {
        guard liveActivityPreferences.enabled, phase == .ready, let sessionID = liveActivitySessionID else {
            liveActivityController.end()
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        let state = ScooterActivityState(
            leading: activityReading(liveActivityPreferences.leading, at: now),
            trailing: activityReading(liveActivityPreferences.trailing, at: now),
            detail: activityReading(liveActivityPreferences.detail, at: now),
            accent: liveActivityAccent
        )
        liveActivityController.refresh(sessionID: sessionID, state: state,
                                       canStart: sceneIsActive && !isInBackground)
    }

    private func activityReading(_ metric: ScooterActivityMetric, at now: TimeInterval) -> ScooterActivityReading {
        func fresh(_ key: String, for age: TimeInterval) -> Double? {
            guard let received = liveActivityReadAt[key], now - received <= age else { return nil }
            return num(key)
        }

        let live = liveTelemetry.reading
        let measurement: (Double?, String)
        switch metric {
        case .averageSpeed: measurement = (live.speed, speedUnit)
        case .battery: measurement = (fresh("1.2", for: 20), "%")
        case .batteryCapacity: measurement = (fresh("1.3", for: 20), "mAh")
        case .power: measurement = (live.electricalWatts, "W")
        case .range: measurement = (estimatedRange, distanceUnit)
        case .tripDistance: measurement = (fresh("1.9", for: 30), distanceUnit)
        case .voltage: measurement = (live.voltage, "V")
        case .current: measurement = (live.current, "A")
        case .batteryTemperature: measurement = (fresh("3.2", for: 45), "°C")
        }
        return ScooterActivityReading(metric: metric, value: measurement.0, unit: measurement.1)
    }

    // MARK: - Ride range

    private func resetRangeSession(connectingTo id: UUID) {
        let now = ProcessInfo.processInfo.systemUptime
        if interruptedRange.map({ $0.id == id && now - $0.at <= Self.rideLinkGrace }) != true {
            rangeEstimator = RideRangeEstimator()
        }
        interruptedRange = nil
        rangeEstimate = nil
        lastRangeRefresh = nil
        lastRangeCharge = nil
        lastRangePower = nil
        lastRangeDistance = nil
        lastRangeMotion = nil
        rangeIsCharging = false
    }

    private func recordRangePower(accepted: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        let reading = liveTelemetry.reading
        // Signed battery current distinguishes pack draw and regeneration. The scooter's
        // separate power property is unsigned, and its reported speed is a ride average.
        let watts = reading.voltage.flatMap { voltage -> Double? in
            guard accepted, (30...60).contains(voltage), let current = reading.current,
                  (-80...80).contains(current) else { return nil }
            return voltage * current
        }
        if watts != nil, !rangeIsCharging { lastRangePower = now }
        rangeEstimator.recordPower(watts: watts, isCharging: rangeIsCharging, at: now)
    }

    private func recordRangeProperty(_ property: FormattedProperty) {
        guard let value = property.num, value.isFinite else { return }
        let now = ProcessInfo.processInfo.systemUptime
        switch property.key {
        case "1.2" where (0...100).contains(value):
            lastRangeCharge = now
        case Self.movingKey:
            if property.type == "BOOL" || value == 0 || value == 2 {
                lastRangeMotion = (value != 0, now)
            }
        case "2.6" where value >= 0:
            lastRangeDistance = now
            let moving: Bool? = lastRangeMotion.flatMap { state in
                now - state.at <= 6 ? state.moving : nil
            }
            let odometerKm = (value / unitMult * 100).rounded() / 100
            rangeEstimator.recordDistance(odometerKm: odometerKm, moving: moving, at: now)
        case "3.10":
            rangeIsCharging = value != 0
            if rangeIsCharging {
                lastRangePower = nil
                rangeEstimator.recordPower(watts: nil, isCharging: true, at: now)
                refreshRangeEstimate(at: now, force: true)
            }
        default:
            break
        }
    }

    private func refreshRangeEstimate(at now: TimeInterval, force: Bool = false) {
        if !force, let lastRangeRefresh, now - lastRangeRefresh < 2 { return }
        lastRangeRefresh = now
        let fresh = (lastRangeCharge.map { now - $0 <= 20 } ?? false)
            && (lastRangePower.map { now - $0 <= 8 } ?? false)
            && (lastRangeDistance.map { now - $0 <= 8 } ?? false)
            && !rangeIsCharging
        let next = fresh ? rangeEstimator.estimate(stateOfCharge: num("1.2"), capacityWh: Self.batteryCapacityWh,
                                                   batteryHealthPercent: num("3.12"),
                                                   batteryTemperatureC: num("3.2")) : nil
        if let next, let rangeEstimate,
           abs(next.kilometers - rangeEstimate.kilometers) < 0.2,
           abs(next.wattHoursPerKilometer - rangeEstimate.wattHoursPerKilometer) < 0.2 { return }
        guard next != rangeEstimate else { return }
        rangeEstimate = next
        snapshotDirty = true
        saveSnapshot()
    }

    /// Apply the properties carried by an unsolicited device push (change notifications).
    private func handleReports(_ objects: [Spec.ParsedObject]) {
        guard currentPollPlan != nil else { return }
        let now = ProcessInfo.processInfo.systemUptime
        for obj in objects where Catalog.names["\(obj.siid).\(obj.piid)"] != nil {
            if livePush {
                if store(obj).num != nil {
                    telemetrySchedule?.noteReport(siid: obj.siid, piid: obj.piid, at: now)
                }
            } else {
                recordRideProperty(obj)
            }
        }
    }

    private func recordRideProperty(_ property: Spec.ParsedObject, includeLiveEstimates: Bool = false) {
        guard phase == .ready, (autoRideCapture || rideArchive.acceptsSamples),
              property.siid != 6, !(property.siid == 3 && property.piid == 9) else { return }
        let reading = liveTelemetry.reading
        let derived = includeLiveEstimates ? RideTelemetryDerived(
            batteryWatts: reading.electricalWatts, powerDirectionKnown: reading.powerDirectionKnown,
            averageSpeedKph: reading.speed.map { $0 / unitMult }, estimatedHeatLossWatts: reading.estimatedHeatLossWatts,
            estimatedTemperatureRiseCelsius: reading.estimatedTemperatureRiseCelsius
        ) : nil
        guard let sample = RideTelemetrySample(property: property, derived: derived) else { return }
        let uptime = ProcessInfo.processInfo.systemUptime
        finishStationaryRide(at: uptime)
        if let value = sample.normalizedNumber {
            switch sample.propertyKey {
            case Self.movingKey:
                if case .boolean(let moving) = sample.value {
                    rideMotion.noteState(moving ? 2 : 0, at: uptime)
                } else {
                    rideMotion.noteState(value, at: uptime)
                }
            case "2.1": rideMotion.noteSpeed(kph: value, at: uptime)
            default: break
            }
        }
        if rideArchive.acceptsSamples {
            rideArchive.record(sample)
        } else if autoRideCapture {
            let expired = ridePreRoll.prefix { uptime - $0.uptime > 15 }.count
            let overflow = max(0, ridePreRoll.count - 383)
            let removeCount = max(expired, overflow)
            if removeCount > 0 { ridePreRoll.removeFirst(removeCount) }
            ridePreRoll.append((uptime, sample))
            if rideMotion.canStartRide {
                openRideCapture(now: sample.recordedAt, preRoll: ridePreRoll.map(\.sample))
            }
        }
    }

    // MARK: - Device info (BLE chip, no login)

    /// Read the BLE chip model and firmware from the info channel once connected.
    private func readDeviceInfo(_ t: Transport, generation: Int) async -> DeviceInfo? {
        var info = DeviceInfo()
        // The GATT read is delivered on its own characteristic, independently of the info reply stream.
        async let bleVersion = try? t.readGatt(0x0004)
        guard alive(generation) else { return nil }
        if let chip = try? await t.infoQuery(3, timeoutMs: 700) { info.chip = AppModel.ascii(chip) }
        guard alive(generation) else { return nil }
        if let mcu = try? await t.infoQuery(1, timeoutMs: 700) { info.mcuVersion = AppModel.ascii(mcu) }
        let version = await bleVersion
        info.bleVersion = version.flatMap(AppModel.ascii)
        return info.isEmpty ? nil : info
    }

    /// Printable ASCII only, trimmed — the info channel null-pads its strings.
    private static func ascii(_ bytes: [UInt8]) -> String? {
        let s = String(decoding: bytes.filter { $0 >= 0x20 && $0 < 0x7f }, as: UTF8.self)
            .trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? nil : s
    }

    // MARK: - Values (optimistic) + units

    func num(_ key: String) -> Double? { storedProperties[key]?.num ?? liveTelemetry.latestProperties[key]?.num }

    /// The value a control should show: what was just sent, else what the scooter reported.
    func intValue(_ key: String) -> Int? {
        if let v = pendingValues[key] { return v }
        return properties[key]?.num.map { Int($0) }
    }

    func boolValue(_ key: String) -> Bool? { intValue(key).map { $0 != 0 } }

    /// The scooter answered for this property (some exist only on other models).
    func isAvailable(_ key: String) -> Bool {
        guard let p = properties[key] else { return false }
        return p.text != "unavailable" && p.text != "empty"
    }

    var cruiseOn: Bool? { boolValue(AppModel.cruiseKey) }
    var isLocked: Bool? { boolValue(AppModel.lockKey) }
    var isMoving: Bool { (num(AppModel.movingKey) ?? 0) != 0 }
    var speedUnit: String { imperial ? "mph" : "km/h" }
    var distanceUnit: String { imperial ? "mi" : "km" }

    // MARK: - SET (control)

    /// Change a writable setting. The lock goes through `setLocked` (it needs confirmation).
    func set(_ key: String, to value: Int) {
        guard phase == .ready, key != AppModel.lockKey, Catalog.isWritable(key), let w = Catalog.writable[key] else { return }
        if let allowed = w.values, !allowed.contains(value) { return }
        // No while-riding restriction: any setting (including the speed mode) can be
        // changed in motion. The scooter still decides whether to accept it.
        if intValue(key) == value && !busyKeys.contains(key) { return }
        enqueue(key: key, typeCode: tcodes[key] ?? w.type, value: value)
    }

    func setBool(_ key: String, _ on: Bool) { set(key, to: on ? 1 : 0) }

    func setCruise(_ on: Bool) { setBool(AppModel.cruiseKey, on) }

    /// Lock / unlock after manual confirmation or the saved scooter's authorized connection preference.
    func setLocked(_ locked: Bool) {
        guard phase == .ready, let w = Catalog.writable[AppModel.lockKey] else { return }
        cancelConnectionLockRequest()
        enqueue(key: AppModel.lockKey, typeCode: tcodes[AppModel.lockKey] ?? w.type, value: locked ? 1 : 0)
    }

    func setAutoUnlockProfileID(_ profileID: String?) {
        guard let profileID else {
            autoUnlockProfileID = nil
            return
        }
        guard !hasPin, profiles.contains(where: { $0.id == profileID }) else { return }
        autoLockRequest = false
        autoUnlockProfileID = profileID
    }

    private var canUnlockOnConnection: Bool {
        #if canImport(UIKit)
        guard UIApplication.shared.applicationState == .active else { return false }
        #endif
        guard let profileID = autoUnlockProfileID, currentProfile?.id == profileID,
              lastAuthenticatedPeripheralID?.uuidString == profileID,
              profiles.contains(where: { $0.id == profileID }) else { return false }
        return !hasPin && !autoLockRequest && phase == .ready && sceneIsActive && !isInBackground &&
            !rideMode && !rideArchive.sessionOpen && !rideMotion.isMoving &&
            !busyKeys.contains(Self.lockKey) && pendingSets.isEmpty
    }

    private func unlockOnConnection(_ client: SpecClient, generation gen: Int) async {
        guard alive(gen), client === spec, canUnlockOnConnection else { return }
        let lock = await readOne(client, 2, 2, timeoutMs: 800)
        guard alive(gen), client === spec, canUnlockOnConnection, lock?.num == 1 else { return }
        let motion = await readOne(client, 2, 7, timeoutMs: 800)
        guard alive(gen), client === spec, canUnlockOnConnection,
              motion?.num == 0, num(Self.movingKey) == 0, num(Self.lockKey) == 1 else { return }
        // Use the ordinary authenticated unlock control and process it in this foreground turn.
        setLocked(false)
        await applyPendingWork(client)
    }

    // The BLE motion state is cached. Ask the user to confirm that the scooter is parked.
    private var canRequestConnectionLock: Bool {
        autoLockRequest && phase == .ready && sceneIsActive && !isInBackground &&
            !rideMode && !rideArchive.sessionOpen && !rideMotion.isMoving &&
            !busyKeys.contains(Self.lockKey)
    }

    private func offerConnectionLock(_ client: SpecClient, generation gen: Int) async {
        guard canRequestConnectionLock else { return }
        let lock = await readOne(client, 2, 2, timeoutMs: 800)
        guard alive(gen), client === spec, canRequestConnectionLock, lock?.num == 0 else { return }
        let motion = await readOne(client, 2, 7, timeoutMs: 800)
        guard alive(gen), client === spec, canRequestConnectionLock,
              motion?.num == 0, num(Self.movingKey) == 0, num(Self.lockKey) == 0 else { return }
        offeredConnectionLockGeneration = gen
        connectionLockRequest = gen
    }

    func dismissConnectionLockRequest() {
        if connectionLockRequest != nil { connectionLockRequest = nil }
    }

    func confirmConnectionLockRequest(_ request: Int) {
        guard offeredConnectionLockGeneration == request else { return }
        offeredConnectionLockGeneration = nil
        dismissConnectionLockRequest()
        guard generation == request, canRequestConnectionLock,
              num(Self.movingKey) == 0, num(Self.lockKey) == 0 else { return }
        // A brief, explicitly confirmed request may be processed by the current poll loop.
        confirmedConnectionLockUntil = ProcessInfo.processInfo.systemUptime + 3
    }

    func cancelConnectionLockRequest() {
        offeredConnectionLockGeneration = nil
        dismissConnectionLockRequest()
        confirmedConnectionLockUntil = nil
    }

    private func enqueue(key: String, typeCode: Int, value: Int) {
        pendingSets.removeAll { $0.key == key }       // the latest tap wins
        pendingReadbacks.removeValue(forKey: key)
        pendingSets.append((key: key, typeCode: typeCode, value: value))
        pendingValues[key] = value
        busyKeys.insert(key)
        controlMessage = nil
    }

    /// Leave a turn for the data scheduler between queued requests.
    private func applyPendingWork(_ spec: SpecClient) async {
        guard sceneIsActive, spec === self.spec else { return }
        if let deadline = confirmedConnectionLockUntil {
            defer {
                if confirmedConnectionLockUntil == deadline { confirmedConnectionLockUntil = nil }
            }
            guard canRequestConnectionLock, ProcessInfo.processInfo.systemUptime < deadline else { return }
            let motion = await readOne(spec, 2, 7, timeoutMs: 800)
            guard spec === self.spec, !Task.isCancelled, canRequestConnectionLock,
                  confirmedConnectionLockUntil == deadline,
                  ProcessInfo.processInfo.systemUptime < deadline,
                  motion?.num == 0, num(Self.movingKey) == 0, num(Self.lockKey) == 0 else { return }
            confirmedConnectionLockUntil = nil
            await performSet(spec, key: Self.lockKey, typeCode: tcodes[Self.lockKey] ?? 0, value: 1)
        } else if !pendingSets.isEmpty {
            let item = pendingSets.removeFirst()
            await performSet(spec, key: item.key, typeCode: item.typeCode, value: item.value)
        } else if let next = pendingReadbacks.min(by: { $0.value.due < $1.value.due }),
                  next.value.due <= ProcessInfo.processInfo.systemUptime {
            pendingReadbacks.removeValue(forKey: next.key)
            await readBack(spec, key: next.key, canRetry: next.value.canRetry)
        } else if let tireReminderWork, await performTireReminderWork(tireReminderWork, using: spec) {
            return
        } else if !pendingProbes.isEmpty {
            let (siid, piid) = pendingProbes.removeFirst()
            await readProbe(spec, siid, piid)
        } else if !pendingActions.isEmpty {
            let (siid, aiid) = pendingActions.removeFirst()
            await performAction(spec, siid: siid, aiid: aiid)
        }
    }

    private func finishControl(_ spec: SpecClient, key: String) {
        guard spec === self.spec, pendingReadbacks[key] == nil,
              !pendingSets.contains(where: { $0.key == key }) else { return }
        busyKeys.remove(key)
        pendingValues[key] = nil
    }

    private func readBack(_ spec: SpecClient, key: String, canRetry: Bool) async {
        defer { finishControl(spec, key: key) }
        let parts = key.split(separator: ".").compactMap { Int($0) }
        guard parts.count == 2 else { return }
        let reading = await readOne(spec, parts[0], parts[1], timeoutMs: 1_000)
        guard spec === self.spec, key == "3.5" else { return }
        if reading?.num != nil {
            refreshAll = true
        } else if canRetry, !pendingSets.contains(where: { $0.key == key }) {
            pendingReadbacks[key] = (ProcessInfo.processInfo.systemUptime + 0.25, false)
        }
    }

    private func performSet(_ spec: SpecClient, key: String, typeCode: Int, value: Int) async {
        let parts = key.split(separator: ".").compactMap { Int($0) }
        guard parts.count == 2 else { return }
        busyKeys.insert(key)
        defer { finishControl(spec, key: key) }
        let label = L10n.text(Catalog.labels[key] ?? key)
        guard let valBytes = Catalog.encode(value, tcode: typeCode) else {
            controlMessage = L10n.format("Solta5 can't change %@ (unsupported value type).", label.lowercased())
            return
        }
        do {
            let res = try await spec.set(siid: parts[0], piid: parts[1], typeCode: typeCode, value: valBytes, timeoutMs: 2_500)
            guard spec === self.spec, !Task.isCancelled else { return }
            if res.ok {
                addEvent("\(label) → \(value): accepted")
                if !pendingSets.contains(where: { $0.key == key }) {
                    // Give the scooter time to apply its setting while telemetry continues.
                    pendingReadbacks[key] = (ProcessInfo.processInfo.systemUptime + 0.25, key == "3.5")
                }
            } else {
                let why = res.status.map { L10n.format("status %lld", Int64($0)) } ?? L10n.text("no answer")
                addEvent("\(label) → \(value): refused (\(why))")
                controlMessage = L10n.format("The scooter refused to change %@ (%@).", label.lowercased(), why)
            }
        } catch {
            guard spec === self.spec, !Task.isCancelled else { return }
            addEvent("\(label): error \(error)")
            controlMessage = L10n.format("Could not change %@: %@", label.lowercased(), String(describing: error))
        }
    }

    // MARK: - Tire pressure reminder

    func setTireReminder(enabled: Bool, intervalDays: Int) {
        guard let reminder = tireMaintenance,
              reminder.reminderOn != enabled || reminder.intervalDays != intervalDays else { return }
        queueTireReminder(enabled ? .enable : .disable, intervalDays: intervalDays)
    }

    func markTiresChecked() {
        guard let reminder = tireMaintenance, reminder.reminderOn else { return }
        queueTireReminder(.restart, intervalDays: reminder.intervalDays == 0 ? 30 : reminder.intervalDays)
    }

    private func queueTireReminder(_ command: TireMaintenance.Command, intervalDays: Int) {
        guard sceneIsActive, !tireReminderBusy, let payload = command.payload(intervalDays: intervalDays) else { return }
        tireReminderError = nil
        tireReminderWork = .write(TireReminderChange(payload: payload, intervalDays: intervalDays,
                                                     enabled: command != .disable,
                                                     restartsClock: command == .restart))
    }

    /// Runs on the same poll loop as all other spec requests, including readback.
    private func performTireReminderWork(_ work: TireReminderWork, using spec: SpecClient) async -> Bool {
        switch work {
        case .write(let change):
            do {
                let result = try await spec.set(siid: TireMaintenance.serviceID, piid: TireMaintenance.propertyID,
                                                typeCode: TireMaintenance.typeCode, value: change.payload, timeoutMs: 2_500)
                guard spec === self.spec, !Task.isCancelled else { return true }
                if result.ok {
                    // The scooter applies this setting asynchronously in its reminder cycle.
                    let now = ProcessInfo.processInfo.systemUptime
                    tireReminderWork = .confirm(change, due: now + 1.2, deadline: now + 5)
                } else {
                    tireReminderError = L10n.text("The scooter did not accept the tire reminder change.")
                    tireReminderWork = nil
                }
            } catch {
                guard spec === self.spec, !Task.isCancelled else { return true }
                tireReminderError = L10n.text("The scooter did not accept the tire reminder change.")
                tireReminderWork = nil
            }
        case .confirm(let change, let due, let deadline):
            guard ProcessInfo.processInfo.systemUptime >= due else { return false }
            let reading = await readOne(spec, TireMaintenance.serviceID, TireMaintenance.propertyID, timeoutMs: 1_000)
            guard spec === self.spec, !Task.isCancelled else { return true }
            let now = ProcessInfo.processInfo.systemUptime
            if let reminder = Catalog.tireMaintenance(reading?.raw), change.matches(reminder) {
                tireReminderWork = nil
            } else if now < deadline {
                tireReminderWork = .confirm(change, due: now + 0.6, deadline: deadline)
            } else {
                tireReminderError = L10n.text("The scooter has not confirmed the tire reminder change.")
                tireReminderWork = nil
            }
        }
        return true
    }

    // MARK: - Developer tools (opt-in)

    /// Queue a read-only read of any property for the raw explorer.
    func probe(siid: Int, piid: Int) {
        guard developerMode, phase == .ready, siid > 0, piid > 0 else { return }
        pendingProbes.removeAll { $0.0 == siid && $0.1 == piid }
        pendingProbes.append((siid, piid))
    }

    /// Read one property and record it in `probeLog` (secrets stay masked by `format`).
    private func readProbe(_ spec: SpecClient, _ siid: Int, _ piid: Int) async {
        let key = "\(siid).\(piid)"
        let time = AppModel.clock.string(from: Date())
        probeSeq += 1
        let reading: ProbeReading
        do {
            let obj = try await spec.get(siid: siid, piid: piid, timeoutMs: 1_200)
            guard spec === self.spec else { return }
            let fmt = obj.map { Catalog.format(siid: siid, piid: piid, tcode: $0.tcode, value: $0.value ?? [], unitMult: unitMult) }
            let status = obj?.status ?? -1
            let rawHex = obj?.value.map { Bytes.hex($0) } ?? ""
            let text: String
            if let obj = obj {
                text = obj.status == 0 ? (fmt?.text ?? "") : "error 0x\(String(obj.status, radix: 16))"
            } else {
                text = "no answer"
            }
            reading = ProbeReading(id: probeSeq, time: time, key: key,
                                   label: Catalog.labels[key] ?? (fmt?.label ?? key),
                                   type: fmt?.type ?? "?", status: status, rawHex: rawHex, text: text)
            // A successful read of a known property also refreshes the normal table.
            if let obj, obj.status == 0 { _ = store(obj) }
        } catch {
            guard spec === self.spec, !Task.isCancelled else { return }
            reading = ProbeReading(id: probeSeq, time: time, key: key, label: Catalog.labels[key] ?? key,
                                   type: "?", status: -1, rawHex: "", text: "\(error)")
        }
        probeLog.insert(reading, at: 0)
        if probeLog.count > 60 { probeLog.removeLast(probeLog.count - 60) }
    }

    private func performAction(_ spec: SpecClient, siid: Int, aiid: Int) async {
        do {
            let res = try await spec.action(siid: siid, aiid: aiid, timeoutMs: 2_500)
            guard spec === self.spec, !Task.isCancelled else { return }
            let msg = res.ok ? "Action \(siid).\(aiid): accepted"
                : "Action \(siid).\(aiid): refused (\(res.status.map { "status \($0)" } ?? "no answer"))"
            controlMessage = msg
            addEvent(msg)
        } catch {
            guard spec === self.spec, !Task.isCancelled else { return }
            controlMessage = "Action \(siid).\(aiid): \(error)"
            addEvent("Action \(siid).\(aiid): error \(error)")
        }
    }

    /// Developer-only write that bypasses the writable allow-list. Still reports
    /// accepted / refused through the normal `performSet` path, so a rejection is harmless.
    func experimentalSet(siid: Int, piid: Int, value: Int) {
        guard developerMode, phase == .ready, siid > 0, piid > 0 else { return }
        let key = "\(siid).\(piid)"
        let fallback = (Catalog.boolProps.contains(key) || key == "4.6") ? 0 : 1
        enqueue(key: key, typeCode: tcodes[key] ?? Catalog.writable[key]?.type ?? fallback, value: value)
    }

    /// Developer-only MIoT action (op=5). No actions are confirmed on this scooter.
    func experimentalAction(siid: Int, aiid: Int) {
        guard developerMode, phase == .ready, siid > 0, aiid > 0 else { return }
        pendingActions.removeAll { $0.0 == siid && $0.1 == aiid }
        pendingActions.append((siid, aiid))
        addEvent("Experimental action \(siid).\(aiid) queued")
    }

    /// Restore the scooter's user settings to defaults (SET 4.6 = 1). Does NOT touch
    /// firmware or the Bluetooth key; the UI confirms before calling this.
    func restoreSettings() {
        guard developerMode, phase == .ready else { return }
        addEvent("Experimental: restoring scooter settings (4.6)")
        experimentalSet(siid: 4, piid: 6, value: 1)
    }

    // MARK: - Snapshot (offline view of the scooter)

    /// Copy the latest battery / odometer / rides into the saved profile (throttled).
    private func saveSnapshot(force: Bool = false) {
        guard snapshotDirty || force, var profile = currentProfile, !properties.isEmpty else { return }
        guard force || Date().timeIntervalSince(lastSnapshotSave) > 20 else { return }
        var snap = profile.snapshot ?? ScooterSnapshot()
        if let v = num("1.2") { snap.battery = v }
        snap.estimatedRangeKm = rangeEstimate?.kilometers
        if let v = num("2.6") { snap.odometer = v }
        if let v = properties["4.5"]?.raw { snap.firmware = v }
        let rides = (1...5).flatMap { properties["6.\($0)"]?.rides ?? [] }
        if !rides.isEmpty { snap.rides = rides }
        snap.imperial = imperial
        snap.updated = Date()
        profile.snapshot = snap
        currentProfile = profile
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) { profiles[idx].snapshot = snap }
        saveProfiles()
        snapshotDirty = false
        lastSnapshotSave = Date()
    }

    /// Rides from the scooter's memory — live when connected, else the saved copy.
    var rides: [RideRecord] {
        let live = (1...5).flatMap { properties["6.\($0)"]?.rides ?? [] }
        if phase == .ready && properties["6.1"] != nil { return live }
        return activeProfile?.snapshot?.rides ?? live
    }

    // MARK: - Ride mode + PIN

    func setRideMode(_ on: Bool) {
        guard rideMode != on else { return }
        rideMode = on
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }

    var hasPin: Bool { UserDefaults.standard.string(forKey: pinKey) != nil }

    func setPin(_ pin: String?) {
        objectWillChange.send()
        if let pin = pin, !pin.isEmpty {
            UserDefaults.standard.set(sha256Hex(pin), forKey: pinKey)
            autoUnlockProfileID = nil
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

}
