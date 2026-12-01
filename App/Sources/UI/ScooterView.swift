import Solta5Core
import SwiftUI

/// Scooter tab: its settings as real controls, battery health, device details,
/// and managing the saved scooter. Works offline from the last snapshot.
struct ScooterView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if let profile = model.activeProfile {
                    ScooterForm(profile: profile)
                } else {
                    ContentUnavailableView {
                        Label("No scooter yet", systemImage: "scooter")
                    } description: {
                        Text("Add your scooter from the Home tab — its settings, battery and details will show up here.")
                    } actions: {
                        Button("Go to Home") { model.tab = .home }
                            .glassButton(prominent: true)
                    }
                }
            }
            .background(Theme.background)
            .navigationTitle(model.activeProfile?.name ?? "Scooter")
        }
    }
}

private struct ScooterForm: View {
    @EnvironmentObject var model: AppModel
    let profile: ScooterProfile
    @State private var confirmLock: Bool?
    @State private var askPin = false
    @State private var renaming = false
    @State private var newName = ""
    @State private var confirmForget = false

    private var live: Bool { model.phase == .ready && model.currentProfile?.id == profile.id }

    var body: some View {
        Form {
            if live, let msg = model.controlMessage {
                Section {
                    Label(msg, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.warn)
                }
            }
            if live {
                RidingSection()
                LightsSection()
                SecuritySection(confirmLock: $confirmLock, askPin: $askPin)
                GeneralSection()
            } else {
                OfflineSection(profile: profile)
            }
            BatterySection(live: live, snapshot: profile.snapshot)
            DeviceSection(live: live, profile: profile)
            manageSection
        }
        .scrollContentBackground(.hidden)
        .modifier(LockGuard(model: model, confirmLock: $confirmLock, askPin: $askPin))
        .alert("Rename scooter", isPresented: $renaming) {
            TextField("Name", text: $newName)
            Button("Save") { model.renameProfile(profile, to: newName) }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Forget \(profile.name)?", isPresented: $confirmForget, titleVisibility: .visible) {
            Button("Forget scooter", role: .destructive) { model.deleteProfile(profile) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its Bluetooth key is removed from this iPhone. You can add it again from your Xiaomi account.")
        }
    }

    private var manageSection: some View {
        Section {
            if live {
                NavigationLink {
                    AllValuesView()
                } label: {
                    RowLabel(title: "All values", subtitle: "Everything the scooter reports", icon: "list.bullet.rectangle")
                }
            }
            Button {
                newName = profile.name
                renaming = true
            } label: {
                RowLabel(title: "Rename", icon: "pencil")
            }
            .foregroundStyle(Theme.ink)
            if live {
                Button(role: .destructive) { model.disconnect() } label: {
                    RowLabel(title: "Disconnect", icon: "xmark.circle")
                        .symbolRenderingMode(.monochrome)
                        .foregroundStyle(Theme.bad)
                }
                .tint(Theme.bad)
            }
            Button(role: .destructive) { confirmForget = true } label: {
                RowLabel(title: "Forget this scooter", icon: "trash")
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(Theme.bad)
            }
            .tint(Theme.bad)
        }
    }
}

// MARK: - Controls

/// A boolean scooter setting as a switch; flips at once, confirmed by the scooter.
private struct SettingToggle: View {
    @EnvironmentObject var model: AppModel
    let key: String
    let title: String
    var subtitle: String?
    let icon: String

    var body: some View {
        Toggle(isOn: Binding(get: { model.boolValue(key) ?? false }, set: { model.setBool(key, $0) })) {
            RowLabel(title: title, subtitle: subtitle, icon: icon, busy: model.busyKeys.contains(key))
        }
        .toggleStyle(MonoToggleStyle())
        .disabled(model.boolValue(key) == nil)
    }
}

/// A setting with a few named values, as a segmented control.
private struct SettingChoice: View {
    @EnvironmentObject var model: AppModel
    let key: String
    let title: String
    var subtitle: String?
    let icon: String
    let options: [(value: Int, label: String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RowLabel(title: title, subtitle: subtitle, icon: icon, busy: model.busyKeys.contains(key))
            Picker(title, selection: Binding(get: { model.intValue(key) ?? -1 }, set: { model.set(key, to: $0) })) {
                ForEach(options.indices, id: \.self) { i in
                    Text(L10n.text(options[i].label)).tag(options[i].value)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(.vertical, 4)
        .disabled(model.intValue(key) == nil)
    }
}

private struct RidingSection: View {
    var body: some View {
        Section {
            SettingToggle(key: AppModel.cruiseKey, title: "Cruise control",
                          subtitle: "Hold the throttle steady a few seconds to lock your speed.",
                          icon: "gauge.with.dots.needle.50percent")
            SettingChoice(key: "2.5", title: "Energy recovery",
                          subtitle: "How hard the motor brakes — and recharges — when you let go of the throttle.",
                          icon: "bolt.circle",
                          options: [(30, "Weak"), (60, "Medium"), (90, "Strong")])
            SettingToggle(key: "2.13", title: "Traction control",
                          subtitle: "Limits wheel spin on slippery ground.", icon: "tirepressure")
            SettingToggle(key: "2.14", title: "Smart downhill",
                          subtitle: "Holds your speed back on long descents.", icon: "arrow.down.forward")
            SettingToggle(key: "2.15", title: "Hill parking",
                          subtitle: "Keeps the scooter from rolling away on a slope.", icon: "parkingsign")
        } header: {
            Text("Riding")
        } footer: {
            Text("Speed mode (P / D / S / X) is on the Home tab. X is a reserved mode that limits the scooter to ~10 km/h. Settings can be changed while riding.")
        }
    }
}

private struct LightsSection: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Section("Lights") {
            SettingToggle(key: AppModel.tailLightKey, title: "Tail light",
                          subtitle: "Keeps the rear light on while you ride.", icon: "light.beacon.max")
            SettingToggle(key: "2.12", title: "Automatic headlight",
                          subtitle: "Turns the headlight on when it gets dark.", icon: "lightbulb")
            if model.isAvailable("2.16") {
                SettingChoice(key: "2.16", title: "Ambient light", icon: "sparkles",
                              options: [(0, "Off"), (1, "On"), (2, "Active")])
            }
        }
    }
}

private struct SecuritySection: View {
    @EnvironmentObject var model: AppModel
    @Binding var confirmLock: Bool?
    @Binding var askPin: Bool

    var body: some View {
        let locked = model.isLocked
        Section {
            HStack {
                RowLabel(title: locked == true ? "Locked" : "Unlocked",
                         subtitle: locked == true ? "The motor won't start until you unlock." : "Lock it when you park.",
                         icon: locked == true ? "lock.fill" : "lock.open",
                         busy: model.busyKeys.contains(AppModel.lockKey))
                Spacer()
                Button(locked == true ? "Unlock" : "Lock") {
                    LockGuard.request(model: model, confirmLock: $confirmLock, askPin: $askPin)
                }
                .glassButton()
                .disabled(locked == nil)
            }
            if model.isAvailable("3.4") {
                LabeledContent("Lock alarm", value: onOff(model.num("3.4")))
            }
        } header: {
            Text("Security")
        } footer: {
            Text(model.hasPin ? "Unlocking asks for your Solta5 PIN." : "Set a PIN in Settings to protect unlocking.")
        }
    }

    private func onOff(_ v: Double?) -> String {
        guard let v = v else { return "—" }
        return v != 0 ? "On" : "Off"
    }
}

private struct GeneralSection: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Section("General") {
            SettingChoice(key: "3.5", title: "Units", subtitle: "For distances and speeds.", icon: "ruler",
                          options: [(1, "Kilometres"), (0, "Miles")])
            SettingToggle(key: "2.17", title: "Bluetooth search", icon: "antenna.radiowaves.left.and.right")
            if model.isAvailable("2.11") {
                LabeledContent("Range algorithm", value: model.properties["2.11"]?.text ?? "—")
            }
        }
    }
}

// MARK: - Read-only sections

private struct OfflineSection: View {
    @EnvironmentObject var model: AppModel
    let profile: ScooterProfile

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(model.phase == .connecting || model.phase == .login ? "Connecting…" : "Not connected")
                    .font(.headline)
                Text(model.autoConnect
                     ? "Switch on the scooter nearby to connect automatically."
                     : "Switch on the scooter nearby, then tap Connect.")
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
            }
            .padding(.vertical, 4)
            if model.nearbyDevice(for: profile) != nil && model.phase != .connecting && model.phase != .login {
                Button { Task { await model.connect(profile: profile) } } label: {
                    Label("Connect", systemImage: "bolt.horizontal.fill").frame(maxWidth: .infinity)
                }
                .glassButton(prominent: true)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
    }
}

private struct BatterySection: View {
    @EnvironmentObject var model: AppModel
    let live: Bool
    let snapshot: ScooterSnapshot?

    var body: some View {
        Section {
            if live {
                LabeledContent("Charge", value: Fmt.percent(model.num("1.2")))
                LabeledContent("Health", value: Fmt.percent(model.num("3.12")))
                LabeledContent("Charge cycles", value: Fmt.whole(model.num("3.11")))
                LabeledContent("Temperature", value: model.num("3.2").map { "\(Fmt.whole($0)) °C" } ?? "—")
                LabeledContent("Charging", value: L10n.text((model.num("3.10") ?? 0) != 0 ? "Yes" : "No"))
                LiveVoltageRow(live: model.liveTelemetry)
                if let info = Catalog.batteryInfo(model.properties["4.7"]?.raw) {
                    LabeledContent("Energy delivered", value: "\(Fmt.num(info.energyKWh, decimals: 2)) kWh")
                    if info.capacityAh > 0 { LabeledContent("Capacity", value: "\(info.capacityAh) Ah") }
                    LabeledContent("Deep discharges", value: "\(info.deepDischarges)")
                }
                if let ext = Catalog.batteryExtremes(model.properties["4.8"]?.raw) {
                    LabeledContent("Extreme temperature", value: Fmt.date(ext.extremeTemperatureAt) ?? L10n.text("Never"))
                    if ext.chargingSeconds > 0 {
                        LabeledContent("Total charge time", value: Fmt.minutes(Double(ext.chargingSeconds) / 60))
                    }
                }
            } else {
                LabeledContent("Last known charge", value: Fmt.percent(snapshot?.battery))
            }
        } header: {
            Text("Battery")
        } footer: {
            if !live { Text("Connect to see the battery's health and history.") }
        }
    }
}

private struct LiveVoltageRow: View {
    let live: LiveScooterTelemetry

    var body: some View {
        TelemetryValue(live: live, select: \.voltage) { voltage in
            LabeledContent("Voltage", value: voltage.map { "\(Fmt.num($0, decimals: 2)) V" } ?? "—")
        }
    }
}

private struct DeviceSection: View {
    @EnvironmentObject var model: AppModel
    let live: Bool
    let profile: ScooterProfile

    var body: some View {
        Section("Device") {
            if live {
                LabeledContent("Odometer", value: model.num("2.6").map { "\(Fmt.num($0)) \(model.distanceUnit)" } ?? "—")
                LabeledContent("Firmware", value: model.properties["4.5"]?.raw ?? "—")
                LabeledContent("Battery firmware", value: model.properties["4.3"]?.raw ?? "—")
                if let chip = model.deviceInfo?.chip { LabeledContent("Bluetooth chip", value: chip) }
                LabeledContent("Scooter temperature", value: model.num("3.3").map { "\(Fmt.whole($0)) °C" } ?? "—")
                if let tire = Catalog.tireMaintenance(model.properties["3.7"]?.raw) {
                    LabeledContent("Tyre reminder", value: tire.reminderOn
                                   ? "Every \(tire.intervalDays) days · \(tire.remainingDays) left"
                                   : "Off")
                }
                LabeledContent("Made", value: Fmt.ymd(model.properties["4.1"]?.raw) ?? "—")
                LabeledContent("Activated", value: Fmt.ymd(model.properties["3.8"]?.raw) ?? "—")
            } else if let snap = profile.snapshot {
                let unit = snap.imperial ? "mi" : "km"
                LabeledContent("Odometer", value: snap.odometer.map { "\(Fmt.num($0)) \(unit)" } ?? "—")
                if let fw = snap.firmware { LabeledContent("Firmware", value: fw) }
                LabeledContent("Last seen", value: Fmt.ago(snap.updated))
            }
            if let mac = profile.mac {
                LabeledContent("Bluetooth address", value: mac)
            }
        }
    }
}

/// Every property the scooter answered, as read (secrets stay hidden).
struct AllValuesView: View {
    @EnvironmentObject var model: AppModel

    private var sorted: [FormattedProperty] {
        model.properties.values
            .filter { $0.siid != 6 }
            .sorted { ($0.siid, $0.piid) < ($1.siid, $1.piid) }
    }

    var body: some View {
        List(sorted, id: \.key) { prop in
            LabeledContent {
                Text(L10n.text(prop.text)).multilineTextAlignment(.trailing)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text(prop.label))
                    Text(prop.key).font(.caption2.monospaced()).foregroundStyle(Theme.dim)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("All values")
        .navigationBarTitleDisplayMode(.inline)
    }
}
