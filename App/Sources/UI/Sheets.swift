import Solta5Core
import SwiftUI

struct PinEntrySheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let title: String
    let verify: (String) -> Bool
    @State private var pin = ""
    @State private var wrong = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "lock.shield").font(.system(size: 40)).foregroundStyle(Theme.ink)
                SecureField("PIN", text: $pin)
                    .keyboardType(.numberPad).multilineTextAlignment(.center)
                    .monoField()
                if wrong { Text("Wrong PIN.").font(.footnote).foregroundStyle(Theme.bad) }
                Button {
                    if verify(pin) { dismiss() } else { wrong = true; pin = "" }
                } label: { Label("Unlock", systemImage: "lock.open").frame(maxWidth: .infinity) }
                    .glassButton(prominent: true).disabled(pin.isEmpty)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium])
        .presentationBackground(.black)
    }
}

/// Prompts for the Mi Home sharing PIN when a cloud key is PIN-protected,
/// then retries fetching the key with it.
struct SharingPinSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let device: XiaomiCloud.CloudDevice
    @State private var pin = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "lock.shield").font(.system(size: 40)).foregroundStyle(Theme.ink)
                Text("“\(device.name)” is shared with a PIN. Enter the Mi Home sharing PIN to fetch its key.")
                    .font(.footnote).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
                SecureField("Sharing PIN", text: $pin)
                    .keyboardType(.numberPad).multilineTextAlignment(.center)
                    .monoField()
                if let err = model.errorText { Text(err).font(.footnote).foregroundStyle(Theme.bad).multilineTextAlignment(.center) }
                Button {
                    Task {
                        await model.selectCloudDevice(device, pincode: pin)
                        if model.pinRequiredDevice == nil { dismiss() } else { pin = "" }
                    }
                } label: {
                    HStack {
                        if model.cloudBusy { ProgressView().tint(.black) }
                        Label("Unlock key", systemImage: "key.fill")
                    }.frame(maxWidth: .infinity)
                }
                .glassButton(prominent: true).disabled(pin.isEmpty || model.cloudBusy)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Sharing PIN").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium])
        .presentationBackground(.black)
    }
}

struct SettingsSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var newPin = ""
    @State private var renameText = ""

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $model.autoCruise) {
                        Label("Turn on when connected", systemImage: "gauge.with.dots.needle.50percent")
                    }
                    .toggleStyle(MonoToggleStyle())
                } header: {
                    Text("Cruise control")
                } footer: {
                    Text("Each time the phone connects to the scooter, Solta5 switches cruise control on if it's off. You can still turn it off from the dashboard.")
                }

                Section {
                    Toggle(isOn: $model.autoConnect) {
                        Label("Connect automatically", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    .toggleStyle(MonoToggleStyle())
                } header: {
                    Text("Connection")
                } footer: {
                    Text("Connects to your saved scooter as soon as it's switched on nearby, and reconnects if the link drops.")
                }

                Section {
                    if model.hasPin {
                        Text("A PIN is required to unlock the scooter from the app.").font(.footnote).foregroundStyle(Theme.dim)
                        Button(role: .destructive) { model.setPin(nil) } label: { Text("Remove PIN") }
                    } else {
                        SecureField("New PIN (4+ digits)", text: $newPin).keyboardType(.numberPad)
                        Button("Set PIN") { if newPin.count >= 4 { model.setPin(newPin); newPin = "" } }
                            .disabled(newPin.count < 4)
                    }
                } header: {
                    Text("Unlock PIN")
                }

                if let profile = model.currentProfile {
                    Section("Scooter name") {
                        TextField(profile.name, text: $renameText)
                        Button("Rename") {
                            if !renameText.isEmpty { model.renameProfile(profile, to: renameText); renameText = "" }
                        }.disabled(renameText.isEmpty)
                    }
                }

                Section {
                    Toggle(isOn: $model.writeEnabled) {
                        Label("Edit all settings", systemImage: "slider.horizontal.3")
                    }
                    .toggleStyle(MonoToggleStyle())
                } header: {
                    Text("Controls")
                } footer: {
                    Text("Cruise control, tail light and lock are always available on the dashboard. This unlocks the other safe settings (ASR, TCS, energy recovery, units…). Firmware is never touched.")
                }

                Section("About") {
                    LabeledContent("Version", value: version)
                    Text("Unsigned build — install with AltStore, SideStore or Sideloadly.")
                        .font(.footnote).foregroundStyle(Theme.dim)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .tint(Theme.ink)
            .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationBackground(.black)
    }
}
