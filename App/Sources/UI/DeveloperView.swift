import Solta5Core
import SwiftUI

/// Opt-in developer tools, built from the BLE/MCU reverse-engineering: hardware info,
/// the one hidden mode the official app never sends (riding mode X), experimental
/// writes to properties Xiaomi leaves read-only, a settings reset, and a full
/// read / write / action explorer for any siid.piid. Everything is unofficial — a
/// write the scooter doesn't recognise is simply refused.
struct DeveloperView: View {
    @EnvironmentObject var model: AppModel
    @State private var siid = 2
    @State private var piid = 3
    @State private var valueText = "1"
    @State private var confirmWrite = false
    @State private var confirmAction = false
    @State private var confirmReset = false

    private var live: Bool { model.phase == .ready }
    private var value: Int { Int(valueText.trimmingCharacters(in: .whitespaces)) ?? 0 }

    var body: some View {
        Form {
            introSection
            if model.deviceInfo != nil { hardwareSection }
            performanceSection
            experimentalSection
            resetSection
            explorerSection
            if !model.probeLog.isEmpty { resultsSection }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .tint(Theme.ink)
        .navigationTitle("Developer")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var introSection: some View {
        Section {
            Label("These tools talk to your scooter directly and are unofficial. Reads are safe; writes and actions are experimental and may be refused.",
                  systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(Theme.warn)
            if !live {
                Text("Connect to the scooter to use the live tools.")
                    .font(.footnote).foregroundStyle(Theme.dim)
            }
        }
    }

    // MARK: - Hardware (info channel 0x001c / 0x0004, no login)

    private var hardwareSection: some View {
        Section("Hardware") {
            if let v = model.deviceInfo?.chip { LabeledContent("Bluetooth chip", value: v) }
            if let v = model.deviceInfo?.bleVersion { LabeledContent("BLE firmware", value: v) }
            if let v = model.deviceInfo?.mcuVersion { LabeledContent("MCU firmware", value: v) }
        }
    }

    // MARK: - Experimental performance mode

    private var performanceSection: some View {
        Section {
            let current = model.intValue(AppModel.modeKey)
            let modeText = current.flatMap { raw in RidingMode.letter(raw: raw).map { "\($0) (raw \(raw))" } } ?? "—"
            LabeledContent("Current mode") {
                Text(modeText).foregroundStyle(Theme.dim)
            }
            Button {
                model.tryPerformanceMode()
            } label: {
                HStack {
                    RowLabel(title: "Try mode X / Performance",
                             subtitle: "Sends riding mode 4. Stop the scooter first.",
                             icon: "bolt.trianglebadge.exclamationmark",
                             busy: model.busyKeys.contains(AppModel.modeKey))
                    Spacer()
                    Image(systemName: "paperplane.fill").foregroundStyle(Theme.dim)
                }
            }
            .foregroundStyle(Theme.ink)
            .disabled(!live || model.isMoving)
        } header: {
            Text("Experimental write")
        } footer: {
            Text("Mode 4 (X) is defined in the firmware but Xiaomi never released it, and it isn't confirmed on this scooter — it may be rejected (harmless). The built-in ~25 km/h ceiling can't be raised without a firmware/NVM write, which Solta5 never does.")
        }
    }

    // MARK: - Experimental toggles (properties Xiaomi leaves read-only)

    private var experimentalSection: some View {
        Section {
            ExperimentalToggle(key: "2.10", title: "ASR (anti-slip)",
                               subtitle: "Separate from traction control; the official app never writes it.", icon: "tirepressure")
            ExperimentalToggle(key: "2.18", title: "Fake shutdown",
                               subtitle: "The scooter looks off but stays reachable over Bluetooth.", icon: "power")
            ExperimentalToggle(key: "3.4", title: "Lock alarm",
                               subtitle: "Sound/vibration when the locked scooter is moved.", icon: "bell.badge")
        } header: {
            Text("Experimental toggles")
        } footer: {
            Text("These are read by the scooter but not written by the official app, so they're unverified. Each change reports whether the scooter accepted it.")
        }
    }

    // MARK: - Settings reset (4.6, write-only)

    private var resetSection: some View {
        Section {
            Button(role: .destructive) {
                confirmReset = true
            } label: {
                RowLabel(title: "Restore scooter settings", subtitle: "Resets the scooter's own user settings to defaults.", icon: "arrow.counterclockwise")
            }
            .foregroundStyle(Theme.bad)
            .disabled(!live)
            .confirmationDialog("Restore scooter settings?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Restore settings", role: .destructive) { model.restoreSettings() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Resets the scooter's user settings (lights, regen, modes…) to factory defaults. Does not touch the firmware or the Bluetooth key.")
            }
        } header: {
            Text("Reset")
        }
    }

    // MARK: - Raw read / write / action explorer

    private var explorerSection: some View {
        Section {
            Picker("Service (siid)", selection: $siid) {
                ForEach(1...6, id: \.self) { Text("\($0)").tag($0) }
            }
            Stepper(value: $piid, in: 1...40) {
                LabeledContent("Property (piid)", value: "\(piid)")
            }
            HStack {
                Text("Value")
                Spacer()
                TextField("int", text: $valueText)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(.numbersAndPunctuation)
                    .frame(maxWidth: 120)
            }
            LabeledContent("Target", value: "\(siid).\(piid)")
            HStack(spacing: 10) {
                Button { model.probe(siid: siid, piid: piid) } label: {
                    Label("Read", systemImage: "arrow.down.circle").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                Button { confirmWrite = true } label: {
                    Label("Write", systemImage: "arrow.up.circle").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                Button { confirmAction = true } label: {
                    Label("Action", systemImage: "bolt.circle").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
            .disabled(!live)
            .listRowBackground(Color.clear)
            if let msg = model.controlMessage {
                Label(msg, systemImage: "info.circle").font(.footnote).foregroundStyle(Theme.dim)
            }
        } header: {
            Text("Raw explorer")
        } footer: {
            Text("Read any siid.piid (read-only, secrets stay hidden). Write sends the integer value (op=0); Action invokes piid as an action id (op=5). A few services (e.g. 5.x) error on this firmware.")
        }
        .confirmationDialog("Write \(value) to \(siid).\(piid)?", isPresented: $confirmWrite, titleVisibility: .visible) {
            Button("Write \(value)", role: .destructive) { model.experimentalSet(siid: siid, piid: piid, value: value) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Sends an unofficial write to the scooter. It may be refused.")
        }
        .confirmationDialog("Invoke action \(siid).\(piid)?", isPresented: $confirmAction, titleVisibility: .visible) {
            Button("Invoke", role: .destructive) { model.experimentalAction(siid: siid, aiid: piid) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Sends an unofficial MIoT action (op=5). No actions are confirmed on this model.")
        }
    }

    private var resultsSection: some View {
        Section("Results") {
            ForEach(model.probeLog) { r in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("\(r.key) · \(r.label)").font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(r.time).font(.caption2.monospaced()).foregroundStyle(Theme.dim)
                    }
                    Text(r.text).font(.footnote).foregroundStyle(r.status == 0 ? Theme.ink : Theme.warn)
                    HStack(spacing: 10) {
                        Text(r.type).font(.caption2).foregroundStyle(Theme.dim)
                        if !r.rawHex.isEmpty {
                            Text("raw \(r.rawHex)").font(.caption2.monospaced()).foregroundStyle(Theme.dim)
                                .lineLimit(1).truncationMode(.middle)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

/// A switch that writes a property the official app leaves read-only (developer use).
private struct ExperimentalToggle: View {
    @EnvironmentObject var model: AppModel
    let key: String
    let title: String
    let subtitle: String
    let icon: String

    var body: some View {
        let parts = key.split(separator: ".").compactMap { Int($0) }
        Toggle(isOn: Binding(
            get: { model.boolValue(key) ?? false },
            set: { on in
                guard parts.count == 2 else { return }
                model.experimentalSet(siid: parts[0], piid: parts[1], value: on ? 1 : 0)
            }
        )) {
            RowLabel(title: title, subtitle: subtitle, icon: icon, busy: model.busyKeys.contains(key))
        }
        .toggleStyle(MonoToggleStyle())
        .disabled(model.phase != .ready || model.boolValue(key) == nil)
    }
}
