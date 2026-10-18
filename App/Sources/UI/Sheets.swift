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
            ZStack {
                Theme.background
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield").font(.system(size: 40)).foregroundStyle(Theme.accent)
                    SecureField("PIN", text: $pin)
                        .textFieldStyle(.roundedBorder).keyboardType(.numberPad).multilineTextAlignment(.center)
                    if wrong { Text("Wrong PIN.").font(.footnote).foregroundStyle(Theme.bad) }
                    Button {
                        if verify(pin) { dismiss() } else { wrong = true; pin = "" }
                    } label: { Label("Unlock", systemImage: "lock.open").frame(maxWidth: .infinity) }
                        .glassButton(prominent: true).disabled(pin.isEmpty)
                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }
}

struct SettingsSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var newPin = ""
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                Form {
                    Section("Unlock PIN") {
                        if model.hasPin {
                            Text("A PIN is required to unlock the scooter.").font(.footnote).foregroundStyle(.secondary)
                            Button(role: .destructive) { model.setPin(nil) } label: { Text("Remove PIN") }
                        } else {
                            SecureField("New PIN (min 4 digits)", text: $newPin).keyboardType(.numberPad)
                            Button("Set PIN") { if newPin.count >= 4 { model.setPin(newPin); newPin = "" } }
                                .disabled(newPin.count < 4)
                        }
                    }
                    if let profile = model.currentProfile {
                        Section("Scooter name") {
                            TextField(profile.name, text: $renameText)
                            Button("Rename") {
                                if !renameText.isEmpty { model.renameProfile(profile, to: renameText); renameText = "" }
                            }.disabled(renameText.isEmpty)
                        }
                    }
                    Section("Controls") {
                        Toggle("Enable control (SET)", isOn: $model.writeEnabled)
                    }
                    Section("About") {
                        LabeledContent("App", value: "Solta5")
                        Text("Unsigned build — install with AltStore / SideStore / Sideloadly.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
