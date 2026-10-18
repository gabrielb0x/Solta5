import Solta5Core
import SwiftUI

struct ConnectView: View {
    @EnvironmentObject var model: AppModel
    @State private var showLogin = false
    @State private var showManual = false
    @State private var showSettings = false

    /// Nearby devices, yours first, then other Scooter 5 Pros, then other Xiaomi gear.
    private var nearby: [DiscoveredScooter] {
        model.ble.discovered.sorted { a, b in
            let ra = rank(a), rb = rank(b)
            return ra != rb ? ra < rb : a.rssi > b.rssi
        }
    }

    private func rank(_ d: DiscoveredScooter) -> Int {
        if model.profile(for: d) != nil || model.isPendingKeyTarget(d) { return 0 }
        return d.isScooter5Pro ? 1 : 2
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                if model.phase == .connecting || model.phase == .login { connectingCard }
                if let notice = model.notice, model.phase == .idle { noticeCard(notice) }

                if !model.profiles.isEmpty { myScootersCard }
                accountCard
                if !model.cloudDevices.isEmpty && model.pendingLtmkHex == nil { cloudDevicesCard }
                if let name = model.pendingDeviceName, model.pendingLtmkHex != nil { pendingBanner(name) }
                bluetoothCard

                if let err = model.errorText, model.phase != .connecting && model.phase != .login {
                    Label(err, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(Theme.bad)
                        .frame(maxWidth: .infinity, alignment: .leading).panel(14)
                }
            }
            .padding(16)
        }
        .onAppear { model.ble.startScan() }
        .sheet(isPresented: $showLogin) { LoginSheet() }
        .sheet(isPresented: $showManual) { ManualKeySheet() }
        .sheet(isPresented: $showSettings) { SettingsSheet() }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Solta5").font(.system(size: 34, weight: .heavy, design: .rounded))
                Text("Xiaomi Scooter 5 Pro").font(.subheadline).foregroundStyle(Theme.dim)
            }
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape").font(.title3).padding(12)
            }
            .glassButton()
        }
        .padding(.top, 12)
    }

    private var connectingCard: some View {
        HStack(spacing: 14) {
            ProgressView().controlSize(.large)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.statusMessage).font(.headline)
                Text("Keep the scooter switched on and close to the phone.").font(.caption).foregroundStyle(Theme.dim)
            }
            Spacer(minLength: 0)
        }
        .panel()
    }

    private func noticeCard(_ text: String) -> some View {
        Label(text, systemImage: "antenna.radiowaves.left.and.right.slash")
            .font(.footnote)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panel(14)
    }

    // MARK: - My scooters

    private var myScootersCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: "scooter", title: model.profiles.count > 1 ? "My scooters" : "My scooter")
            ForEach(model.profiles) { p in
                let device = model.ble.discovered.first(where: { model.profile(for: $0)?.id == p.id })
                HStack(spacing: 12) {
                    Image(systemName: "scooter").font(.title2).frame(width: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name).fontWeight(.semibold)
                        Text(device != nil ? (model.autoConnect ? "Nearby — connecting automatically" : "Nearby")
                                           : "Not in range — switch it on")
                            .font(.caption).foregroundStyle(Theme.dim)
                    }
                    Spacer()
                    if let device = device {
                        Button("Connect") { Task { await model.connect(to: device) } }
                            .glassButton(prominent: true)
                            .disabled(model.phase == .connecting || model.phase == .login)
                    }
                }
                .contextMenu {
                    Button(role: .destructive) { model.deleteProfile(p) } label: { Label("Forget this scooter", systemImage: "trash") }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    // MARK: - Account

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: "person.crop.circle", title: "Xiaomi account")
            if model.cloudLoggedIn {
                Label("Signed in", systemImage: "checkmark.seal.fill").font(.subheadline)
                HStack {
                    Button { Task { await model.loadDevices() } } label: {
                        HStack {
                            if model.cloudBusy { ProgressView().tint(.black) }
                            Text(model.profiles.isEmpty ? "Get my scooter's key" : "Reload my scooters")
                        }
                    }
                    .glassButton(prominent: model.profiles.isEmpty)
                    .disabled(model.cloudBusy)
                    Spacer()
                    Button(role: .destructive) { model.logOutCloud() } label: { Text("Sign out") }.glassButton()
                }
            } else {
                Text(model.profiles.isEmpty
                     ? "Sign in once to fetch your scooter's Bluetooth key. After that the app connects on its own."
                     : "Not needed to ride — only to add a scooter or refresh its key.")
                    .font(.footnote).foregroundStyle(Theme.dim)
                HStack {
                    Button { showLogin = true } label: { Label("Sign in", systemImage: "person.badge.key.fill") }
                        .glassButton(prominent: model.profiles.isEmpty)
                    Button { showManual = true } label: { Label("Enter key", systemImage: "number") }
                        .glassButton()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private var cloudDevicesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(icon: "list.bullet", title: "On your account")
            ForEach(model.cloudDevices) { d in
                Button { Task { await model.selectCloudDevice(d) } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(d.name).fontWeight(.medium)
                            Text([d.model, d.mac].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(Theme.dim)
                        }
                        Spacer()
                        Image(systemName: "key.horizontal").foregroundStyle(Theme.dim)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, 6)
                if d.id != model.cloudDevices.last?.id { Divider().overlay(Theme.hairline) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func pendingBanner(_ name: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
            Text(model.pendingMac != nil
                 ? "Key for \(name) ready — Solta5 will connect as soon as it sees the scooter."
                 : "Key for \(name) ready — tap your scooter below.")
                .font(.footnote)
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel(14)
    }

    // MARK: - Bluetooth

    private var bluetoothCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(icon: "dot.radiowaves.left.and.right", title: "Nearby")
                if model.ble.isScanning { ProgressView().controlSize(.small) }
                Button { model.ble.isScanning ? model.ble.stopScan() : model.ble.startScan() } label: {
                    Image(systemName: model.ble.isScanning ? "stop.circle" : "arrow.clockwise")
                }
                .buttonStyle(.plain)
            }
            if model.ble.unauthorized {
                Text("Allow Bluetooth for Solta5 in Settings › Privacy & Security › Bluetooth.").font(.footnote).foregroundStyle(Theme.warn)
            } else if !model.ble.poweredOn {
                Text("Turn on Bluetooth to find your scooter.").font(.footnote).foregroundStyle(Theme.warn)
            } else if nearby.isEmpty {
                Text("Looking for scooters… wake yours up and keep it close.")
                    .font(.footnote).foregroundStyle(Theme.dim)
            }
            ForEach(nearby) { dev in
                Button { Task { await model.connect(to: dev) } } label: {
                    HStack(spacing: 12) {
                        Image(systemName: dev.isScooter5Pro ? "scooter" : "dot.radiowaves.right")
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(model.profile(for: dev)?.name ?? dev.name).fontWeight(.medium)
                            Text(subtitle(dev)).font(.caption).foregroundStyle(Theme.dim)
                        }
                        Spacer()
                        signalBars(dev.rssi)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).padding(.vertical, 6)
                .disabled(model.phase == .connecting || model.phase == .login)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func subtitle(_ d: DiscoveredScooter) -> String {
        var parts = [String]()
        if model.profile(for: d) != nil { parts.append("Saved") } else if model.isPendingKeyTarget(d) { parts.append("Yours (from account)") }
        if let mac = d.mac { parts.append(mac) }
        if parts.isEmpty { parts.append(d.isScooter5Pro ? "Scooter 5 Pro" : "Xiaomi device") }
        return parts.joined(separator: " · ")
    }

    private func signalBars(_ rssi: Int) -> some View {
        let level = rssi > -60 ? 3 : (rssi > -75 ? 2 : 1)
        return HStack(alignment: .bottom, spacing: 2) {
            ForEach(1...3, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(i <= level ? Theme.ink : Theme.faint)
                    .frame(width: 4, height: CGFloat(4 + i * 4))
            }
        }
    }
}
