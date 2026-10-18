import SwiftUI
import Solta5Core

struct ConnectView: View {
    @EnvironmentObject var model: AppModel
    @State private var showLogin = false
    @State private var showManual = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                accountCard

                if !model.cloudDevices.isEmpty { cloudDevicesCard }
                if let name = model.pendingDeviceName, model.pendingLtmkHex != nil { pendingBanner(name) }

                bluetoothCard
                if !model.profiles.isEmpty { profilesCard }

                if let err = model.errorText {
                    Text(err).font(.footnote).foregroundStyle(Theme.bad)
                        .frame(maxWidth: .infinity, alignment: .leading).panel(14)
                }
                if model.phase == .connecting || model.phase == .login {
                    HStack(spacing: 10) { ProgressView(); Text(model.statusMessage).font(.footnote) }
                        .frame(maxWidth: .infinity, alignment: .leading).panel(14)
                }
            }
            .padding(16)
        }
        .onAppear { model.ble.startScan() }
        .sheet(isPresented: $showLogin) { LoginSheet() }
        .sheet(isPresented: $showManual) { ManualKeySheet() }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(systemName: "scooter")
                .font(.system(size: 40)).foregroundStyle(Theme.accent)
            Text("Solta5").font(.system(size: 30, weight: .bold, design: .rounded))
            Text("Xiaomi Scooter 5 Pro companion").font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.top, 24).padding(.bottom, 4)
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: "person.crop.circle", title: "Xiaomi account")
            if model.cloudLoggedIn {
                HStack { Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.ok); Text("Signed in") }
                HStack {
                    Button { Task { await model.loadDevices() } } label: {
                        Label("Load my scooters", systemImage: "arrow.clockwise")
                    }.glassButton(prominent: true)
                    Button(role: .destructive) { model.logOutCloud() } label: { Text("Sign out") }.glassButton()
                }
                if model.cloudBusy { ProgressView() }
            } else {
                Text("Sign in to fetch your scooter's key and device list.")
                    .font(.footnote).foregroundStyle(.secondary)
                HStack {
                    Button { showLogin = true } label: { Label("Sign in", systemImage: "key.fill") }
                        .glassButton(prominent: true)
                    Button { showManual = true } label: { Label("Enter key", systemImage: "number") }
                        .glassButton()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private var cloudDevicesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(icon: "list.bullet", title: "Your scooters (cloud)")
            ForEach(model.cloudDevices) { d in
                Button { Task { await model.selectCloudDevice(d) } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(d.name).fontWeight(.medium)
                            Text([d.model, d.mac].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "key.horizontal").foregroundStyle(Theme.accent)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, 6)
                if d.id != model.cloudDevices.last?.id { Divider().opacity(0.3) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func pendingBanner(_ name: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill").foregroundStyle(Theme.ok)
            Text("Key for \(name) ready — pick it under Bluetooth below.").font(.footnote)
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel(14)
    }

    private var bluetoothCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(icon: "dot.radiowaves.left.and.right", title: "Bluetooth")
                if model.ble.isScanning { ProgressView().controlSize(.small) }
                Button { model.ble.isScanning ? model.ble.stopScan() : model.ble.startScan() } label: {
                    Image(systemName: model.ble.isScanning ? "stop.circle" : "arrow.clockwise")
                }
            }
            if !model.ble.poweredOn {
                Text("Turn on Bluetooth to find your scooter.").font(.footnote).foregroundStyle(Theme.warn)
            } else if model.ble.discovered.isEmpty {
                Text("Scanning for your scooter… wake it up and keep it close.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(model.ble.discovered) { dev in
                Button { handleTap(dev.id) } label: {
                    HStack {
                        Image(systemName: "scooter")
                        VStack(alignment: .leading, spacing: 2) {
                            Text(dev.name).fontWeight(.medium)
                            if let p = model.profile(for: dev.id) {
                                Text("Saved: \(p.name)").font(.caption).foregroundStyle(Theme.ok)
                            } else {
                                Text("signal \(dev.rssi) dBm").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).padding(.vertical, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private var profilesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(icon: "bookmark.fill", title: "Saved scooters")
            ForEach(model.profiles) { p in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name).fontWeight(.medium)
                        Text("key \(p.ltmkHex.prefix(4))…").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let uuid = UUID(uuidString: p.id), model.ble.discovered.contains(where: { $0.id == uuid }) {
                        Button("Connect") { handleTap(uuid) }.glassButton(prominent: true).controlSize(.small)
                    } else {
                        Text("not in range").font(.caption).foregroundStyle(.secondary)
                    }
                    Button(role: .destructive) { model.deleteProfile(p) } label: { Image(systemName: "trash") }
                        .buttonStyle(.plain).foregroundStyle(Theme.bad)
                }
                .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func handleTap(_ id: UUID) {
        if let profile = model.profile(for: id) {
            Task { await model.connectSaved(profile, peripheralId: id) }
        } else if model.pendingLtmkHex != nil {
            Task { await model.connectNew(peripheralId: id) }
        } else {
            model.errorText = "Load a scooter key from your account first (or enter one manually)."
        }
    }
}
