import Solta5Core
import SwiftUI

/// Home tab: the live dashboard when connected; otherwise your scooter's status and
/// what's nearby; on first launch, a short guided setup.
struct HomeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    content
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
                .animation(.easeInOut(duration: 0.3), value: model.phase)
            }
            .background(Theme.background)
            .navigationTitle(navTitle)
            .toolbar { toolbarContent }
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.phase == .ready {
            DashboardSection()
        } else if model.profiles.isEmpty && model.pendingLtmkHex == nil {
            OnboardingSection()
        } else {
            ConnectSection()
        }
    }

    private var navTitle: String {
        if model.phase == .ready, let p = model.currentProfile { return p.name }
        return "Solta5"
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if model.phase == .ready {
            ToolbarItem(placement: .topBarTrailing) {
                Button { model.setRideMode(true) } label: { Image(systemName: "speedometer") }
                    .accessibilityLabel("Ride mode")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) { model.disconnect() } label: {
                        Label("Disconnect", systemImage: "xmark.circle")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("More")
            }
        }
    }
}

// MARK: - Connected dashboard

private struct DashboardSection: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmLock: Bool?
    @State private var askPin = false

    var body: some View {
        VStack(spacing: 14) {
            HeroCard()
            if let fault = model.num("1.8"), fault != 0 {
                FaultBanner(code: Int(fault))
            }
            CruiseCard()
            ModeCard()
            HStack(spacing: 12) {
                ControlTile(icon: "light.beacon.max", title: "Tail light",
                            isOn: model.boolValue(AppModel.tailLightKey),
                            busy: model.busyKeys.contains(AppModel.tailLightKey)) {
                    model.setBool(AppModel.tailLightKey, !(model.boolValue(AppModel.tailLightKey) ?? false))
                }
                ControlTile(icon: model.isLocked == true ? "lock.fill" : "lock.open",
                            title: "Lock",
                            isOn: model.isLocked,
                            busy: model.busyKeys.contains(AppModel.lockKey),
                            onText: "Locked", offText: "Unlocked") {
                    LockGuard.request(model: model, confirmLock: $confirmLock, askPin: $askPin)
                }
            }
            if let msg = model.controlMessage {
                Label(msg, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.warn)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(14)
            }
            LiveMetrics()
        }
        .modifier(LockGuard(model: model, confirmLock: $confirmLock, askPin: $askPin))
    }
}

/// Battery ring + range, with the scooter's state as chips.
private struct HeroCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            BatteryRing(pct: model.num("1.2"), charging: (model.num("3.10") ?? 0) != 0, size: 118, lineWidth: 11)
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Range").font(.caption).foregroundStyle(Theme.dim)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(Fmt.num(model.num("1.7")))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text(model.distanceUnit).font(.subheadline).foregroundStyle(Theme.dim)
                    }
                }
                chips
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private var chips: some View {
        HStack(spacing: 6) {
            if let raw = model.intValue(AppModel.modeKey), let letter = RidingMode.letter(raw: raw) {
                Chip(text: letter, kind: .strong)
            }
            if model.isLocked == true {
                Chip(text: "Locked", kind: .warn, icon: "lock.fill")
            } else if model.isMoving {
                Chip(text: "Riding", icon: "figure.outdoor.cycle")
            } else {
                Chip(text: "Live", icon: "dot.radiowaves.left.and.right")
            }
        }
    }
}

private struct FaultBanner: View {
    let code: Int

    var body: some View {
        let what = Catalog.faultLabels[code] ?? "unknown fault"
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text("Fault \(code)").font(.headline)
                Text(what.prefix(1).uppercased() + what.dropFirst()).font(.footnote)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.white)
        .padding(16)
        .background(Theme.bad.opacity(0.85), in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }
}

/// The headline control: cruise control on/off.
struct CruiseCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let on = model.cruiseOn
        let busy = model.busyKeys.contains(AppModel.cruiseKey)
        let active = on == true
        let shape = RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
        Button {
            if let on = on { model.setCruise(!on) }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "gauge.with.dots.needle.50percent")
                    .font(.system(size: 28, weight: .semibold))
                    .frame(width: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Cruise control").font(.headline)
                    Text(subtitle(on: on))
                        .font(.footnote)
                        .foregroundStyle(active ? Color.black.opacity(0.65) : Theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if busy {
                    ProgressView().tint(active ? .black : .white)
                } else {
                    Text(on == nil ? "—" : (active ? "ON" : "OFF"))
                        .font(.system(.subheadline, design: .rounded).weight(.heavy))
                        .padding(.vertical, 7).padding(.horizontal, 12)
                        .background(Capsule().fill(active ? Color.black : Color.white))
                        .foregroundStyle(active ? Color.white : Color.black)
                }
            }
            .foregroundStyle(active ? Color.black : Theme.ink)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { if active { shape.fill(Color.white) } }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: shape)
        .disabled(on == nil)
        .animation(.easeInOut(duration: 0.25), value: active)
        .sensoryFeedback(.selection, trigger: active)
        .accessibilityValue(on == nil ? "Unknown" : (active ? "On" : "Off"))
    }

    private func subtitle(on: Bool?) -> String {
        let auto = model.autoCruise ? " Turns on by itself when you connect." : ""
        switch on {
        case true?: return "Hold the throttle steady a few seconds to lock your speed." + auto
        case false?: return "Tap to turn it on." + auto
        default: return "Reading the scooter…"
        }
    }
}

/// P / D / S — only while standing still.
private struct ModeCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let busy = model.busyKeys.contains(AppModel.modeKey)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Speed mode").font(.headline)
                Spacer()
                if busy {
                    ProgressView().controlSize(.small)
                } else if model.isMoving {
                    Text("Stop to change").font(.caption).foregroundStyle(Theme.dim)
                } else if model.intValue(AppModel.modeKey) == 4 {
                    Text("X mode").font(.caption).foregroundStyle(Theme.dim)
                }
            }
            .padding(.horizontal, 4)
            ModeSelector(current: model.intValue(AppModel.modeKey),
                         enabled: !model.isMoving && model.intValue(AppModel.modeKey) != nil) { mode in
                model.set(AppModel.modeKey, to: mode.rawValue)
            }
        }
        .padding(.top, 4)
    }
}

private struct LiveMetrics: View {
    @EnvironmentObject var model: AppModel
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GroupTitle(title: "Live", detail: "Updated \(model.lastUpdate)")
            LazyVGrid(columns: columns, spacing: 10) {
                MetricTile(title: "Speed", value: Fmt.num(model.num("2.1")), unit: model.speedUnit)
                MetricTile(title: "Power", value: Fmt.whole(model.num("1.6")), unit: "W")
                MetricTile(title: "Trip", value: Fmt.num(model.num("1.9")), unit: model.distanceUnit)
                MetricTile(title: "Voltage", value: Fmt.num(model.num("1.4")), unit: "V")
                MetricTile(title: "Current", value: Fmt.num(model.num("1.5")), unit: "A")
                MetricTile(title: "Ride time", value: model.properties["2.8"]?.text ?? "—")
            }
        }
    }
}

// MARK: - Not connected

private struct ConnectSection: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 14) {
            if let p = model.activeProfile {
                ScooterStatusCard(profile: p)
            }
            if let name = model.pendingDeviceName, model.pendingLtmkHex != nil {
                Label(model.pendingMac != nil
                      ? "Key for \(name) ready — Solta5 connects as soon as it sees the scooter."
                      : "Key for \(name) ready — tap your scooter below.",
                      systemImage: "key.fill")
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(14)
            }
            if let notice = model.notice {
                Label(notice, systemImage: "antenna.radiowaves.left.and.right.slash")
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(14)
            }
            if let err = model.errorText, model.phase != .connecting && model.phase != .login {
                Label(err, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.bad)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(14)
            }
            NearbySection()
        }
    }
}

/// Your scooter while it isn't connected: where it is, what it last said, one button.
private struct ScooterStatusCard: View {
    @EnvironmentObject var model: AppModel
    let profile: ScooterProfile

    var body: some View {
        let nearby = model.nearbyDevice(for: profile)
        let busy = model.phase == .connecting || model.phase == .login
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "scooter")
                    .font(.title2.weight(.semibold))
                    .frame(width: 52, height: 52)
                    .background(Theme.faint, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(profile.name).font(.title3.weight(.semibold)).lineLimit(1)
                    Text(stateText(nearby: nearby != nil, busy: busy))
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                }
                Spacer(minLength: 0)
                if let device = nearby, !busy { SignalBars(rssi: device.rssi) }
            }
            if let snap = profile.snapshot {
                snapshotRow(snap)
            }
            if busy {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(model.statusMessage).font(.subheadline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            } else if nearby != nil {
                Button { Task { await model.connect(profile: profile) } } label: {
                    Label("Connect", systemImage: "bolt.horizontal.fill").frame(maxWidth: .infinity)
                }
                .glassButton(prominent: true)
            }
        }
        .card()
    }

    private func stateText(nearby: Bool, busy: Bool) -> String {
        if busy { return "Connecting…" }
        if nearby { return model.autoConnect ? "Nearby — connecting automatically" : "Nearby" }
        if !model.ble.poweredOn { return "Bluetooth is off" }
        return model.autoConnect ? "Switch it on nearby — Solta5 connects by itself" : "Not in range"
    }

    private func snapshotRow(_ snap: ScooterSnapshot) -> some View {
        let unit = snap.imperial ? "mi" : "km"
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                snapshotItem("Battery", snap.battery.map { "\(Int($0.rounded()))%" } ?? "—")
                snapshotItem("Range", snap.range.map { "\(Fmt.num($0)) \(unit)" } ?? "—")
                snapshotItem("Odometer", snap.odometer.map { "\(Fmt.whole($0)) \(unit)" } ?? "—")
            }
            Text("Last seen \(Fmt.ago(snap.updated))")
                .font(.caption2)
                .foregroundStyle(Theme.dim)
        }
    }

    private func snapshotItem(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(Theme.dim)
            Text(value).font(.subheadline.weight(.semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Everything Xiaomi nearby, yours first.
struct NearbySection: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Nearby").font(.title3.weight(.semibold))
                if model.ble.isScanning { ProgressView().controlSize(.small) }
                Spacer()
                Button {
                    if model.ble.isScanning { model.ble.stopScan() } else { model.ble.startScan() }
                } label: {
                    Image(systemName: model.ble.isScanning ? "stop.fill" : "arrow.clockwise")
                        .font(.footnote.weight(.semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel(model.ble.isScanning ? "Stop searching" : "Search again")
            }
            .padding(.horizontal, 4)
            .padding(.top, 10)
            VStack(alignment: .leading, spacing: 0) {
                if model.ble.unauthorized {
                    hint("Allow Bluetooth for Solta5 in Settings › Privacy & Security › Bluetooth.", color: Theme.warn)
                } else if !model.ble.poweredOn {
                    hint("Turn on Bluetooth to find your scooter.", color: Theme.warn)
                } else if model.nearbySorted.isEmpty {
                    hint("Looking for scooters… wake yours up and keep it close.", color: Theme.dim)
                }
                ForEach(model.nearbySorted) { dev in
                    row(dev)
                    if dev.id != model.nearbySorted.last?.id {
                        Divider().overlay(Theme.hairline).padding(.leading, 44)
                    }
                }
            }
            .card(14)
        }
    }

    private func hint(_ text: String, color: Color) -> some View {
        Text(text).font(.footnote).foregroundStyle(color).padding(.vertical, 4)
    }

    private func row(_ dev: DiscoveredScooter) -> some View {
        Button { Task { await model.connect(to: dev) } } label: {
            HStack(spacing: 12) {
                Image(systemName: dev.isScooter5Pro ? "scooter" : "dot.radiowaves.right")
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.profile(for: dev)?.name ?? dev.name).fontWeight(.medium).lineLimit(1)
                    Text(subtitle(dev)).font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
                }
                Spacer()
                SignalBars(rssi: dev.rssi)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(model.phase == .connecting || model.phase == .login)
    }

    private func subtitle(_ d: DiscoveredScooter) -> String {
        var parts = [String]()
        if model.profile(for: d) != nil {
            parts.append("Saved")
        } else if model.isPendingKeyTarget(d) {
            parts.append("Yours (from account)")
        }
        if let mac = d.mac { parts.append(mac) }
        if parts.isEmpty { parts.append(d.isScooter5Pro ? "Scooter 5 Pro" : "Xiaomi device") }
        return parts.joined(separator: " · ")
    }
}

// MARK: - First launch

private struct OnboardingSection: View {
    @EnvironmentObject var model: AppModel
    @State private var showLogin = false
    @State private var showManual = false

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "scooter")
                    .font(.system(size: 34, weight: .semibold))
                    .frame(width: 64, height: 64)
                    .glassEffect(.regular, in: .circle)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Add your scooter").font(.title2.weight(.bold))
                    Text("Solta5 needs your scooter's Bluetooth key once. It comes from your Xiaomi account — after that, the app connects by itself.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 10) {
                    step(1, "Sign in to your Xiaomi account", done: model.cloudLoggedIn)
                    step(2, "Pick your scooter", done: false)
                    step(3, "Switch it on next to your phone", done: false)
                }
                if !model.cloudLoggedIn {
                    VStack(spacing: 10) {
                        Button { showLogin = true } label: {
                            Label("Sign in with Xiaomi", systemImage: "person.badge.key.fill").frame(maxWidth: .infinity)
                        }
                        .glassButton(prominent: true)
                        Button { showManual = true } label: {
                            Label("I have the key", systemImage: "number").frame(maxWidth: .infinity)
                        }
                        .glassButton()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(20)

            if model.cloudLoggedIn {
                AccountDevicesCard()
            }
            if let err = model.errorText {
                Label(err, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.bad)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(14)
            }
            NearbySection()
        }
        .sheet(isPresented: $showLogin) { LoginSheet() }
        .sheet(isPresented: $showManual) { ManualKeySheet() }
    }

    private func step(_ n: Int, _ text: String, done: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(done ? Color.white : Theme.faint)
                if done {
                    Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(Color.black)
                } else {
                    Text("\(n)").font(.caption.weight(.bold))
                }
            }
            .frame(width: 26, height: 26)
            Text(text).font(.subheadline)
        }
    }
}

/// The scooters on the signed-in Xiaomi account; tap one to fetch its key.
struct AccountDevicesCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GroupTitle(title: "On your account")
            VStack(alignment: .leading, spacing: 0) {
                if model.cloudDevices.isEmpty {
                    Button { Task { await model.loadDevices() } } label: {
                        HStack {
                            if model.cloudBusy { ProgressView().tint(.black) }
                            Text(model.cloudBusy ? "Loading…" : "Load my scooters")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .glassButton(prominent: true)
                    .disabled(model.cloudBusy)
                    .padding(.vertical, 4)
                }
                ForEach(model.cloudDevices) { d in
                    Button { Task { await model.selectCloudDevice(d) } } label: {
                        HStack(spacing: 12) {
                            Image(systemName: d.isScooter ? "scooter" : "shippingbox").frame(width: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(d.name).fontWeight(.medium).lineLimit(1)
                                Text([d.model, d.mac].compactMap { $0 }.joined(separator: " · "))
                                    .font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
                            }
                            Spacer()
                            trailing(d)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(model.cloudBusy)
                    if d.id != model.cloudDevices.last?.id {
                        Divider().overlay(Theme.hairline).padding(.leading, 44)
                    }
                }
            }
            .card(14)
            Text("Shared with you? You'll be asked for the Mi Home sharing PIN.")
                .font(.caption)
                .foregroundStyle(Theme.dim)
                .padding(.horizontal, 4)
        }
    }

    @ViewBuilder
    private func trailing(_ d: XiaomiCloud.CloudDevice) -> some View {
        if model.isPendingKey(for: d) {
            Label("Key ready", systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold))
        } else if model.hasProfile(for: d) {
            Text("Saved").font(.caption).foregroundStyle(Theme.dim)
        } else {
            Image(systemName: "key.horizontal").foregroundStyle(Theme.dim)
        }
    }
}
