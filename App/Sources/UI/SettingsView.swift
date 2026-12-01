import Solta5Core
import SwiftUI
import UIKit

/// Settings tab: how Solta5 behaves, the Xiaomi account, saved scooters, diagnostics.
struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.openURL) private var openURL
    @State private var showLogin = false
    @State private var showManual = false
    @State private var showSetPin = false
    @State private var confirmSignOut = false

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("App") {
                    NavigationLink {
                        AppearanceSettingsView()
                    } label: {
                        RowLabel(title: "Appearance & Display", icon: "paintpalette")
                    }
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        RowLabel(title: "App language", subtitle: "Choose English or French in iOS Settings.", icon: "globe")
                    }
                }
                connectionSection
                securitySection
                accountSection
                if !model.profiles.isEmpty { scootersSection }
                diagnosticsSection
                developerSection
                aboutSection
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Settings")
            .sheet(isPresented: $showLogin) { LoginSheet() }
            .sheet(isPresented: $showManual) { ManualKeySheet() }
            .sheet(isPresented: $showSetPin) { SetPinSheet() }
            .confirmationDialog("Sign out of Xiaomi?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { model.logOutCloud() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your saved scooters keep working — signing in is only needed to add one or refresh its key.")
            }
        }
    }

    private var connectionSection: some View {
        Section("Connection") {
            Toggle(isOn: $model.autoConnect) {
                RowLabel(title: "Connect automatically",
                         subtitle: "As soon as your scooter is on nearby, and again if the link drops.",
                         icon: "antenna.radiowaves.left.and.right")
            }
            .toggleStyle(MonoToggleStyle())
            Toggle(isOn: $model.autoCruise) {
                RowLabel(title: "Cruise control on connect",
                         subtitle: "Switches cruise control on every time the phone connects.",
                         icon: "gauge.with.dots.needle.50percent")
            }
            .toggleStyle(MonoToggleStyle())
            Toggle(isOn: $model.livePush) {
                RowLabel(title: "Live updates",
                         subtitle: "Shows updates from scooter notifications between Bluetooth reads.",
                         icon: "bolt.horizontal")
            }
            .toggleStyle(MonoToggleStyle())
            Toggle(isOn: $model.backgroundReadings) {
                RowLabel(title: "Background readings",
                         subtitle: "Refreshes live readings when iOS lets Solta5 run in the background.",
                         icon: "moon.zzz")
            }
            .toggleStyle(MonoToggleStyle())
        }
    }

    private var securitySection: some View {
        Section {
            Button { showSetPin = true } label: {
                RowLabel(title: model.hasPin ? "Change unlock PIN" : "Set an unlock PIN", icon: "lock.shield")
            }
            if model.hasPin {
                Button(role: .destructive) { model.setPin(nil) } label: {
                    RowLabel(title: "Remove PIN", icon: "lock.open")
                }
                .foregroundStyle(Theme.bad)
                .tint(Theme.bad)
            }
        } header: {
            Text("Security")
        } footer: {
            Text("Solta5 asks for the PIN before unlocking the scooter. Locking never needs it.")
        }
    }

    private var accountSection: some View {
        Section {
            if model.cloudLoggedIn {
                LabeledContent {
                    Image(systemName: "checkmark.seal.fill")
                } label: {
                    RowLabel(title: "Signed in", icon: "person.crop.circle")
                }
                NavigationLink {
                    AccountScreen()
                } label: {
                    RowLabel(title: "Scooters on this account", subtitle: "Fetch or refresh a scooter's key", icon: "key.horizontal")
                }
                Button(role: .destructive) { confirmSignOut = true } label: {
                    RowLabel(title: "Sign out", icon: "rectangle.portrait.and.arrow.right")
                }
                .foregroundStyle(Theme.bad)
                .tint(Theme.bad)
            } else {
                Button { showLogin = true } label: {
                    RowLabel(title: "Sign in with Xiaomi", subtitle: "Password or QR code", icon: "person.badge.key.fill")
                }
            }
            Button { showManual = true } label: {
                RowLabel(title: "Enter a key manually", icon: "number")
            }
        } header: {
            Text("Xiaomi account")
        } footer: {
            Text("Only needed to add a scooter or refresh its key. Your password goes to Xiaomi only.")
        }
    }

    private var scootersSection: some View {
        Section {
            ForEach(model.profiles) { p in
                HStack {
                    RowLabel(title: p.name, subtitle: subtitle(p), icon: "scooter", localizesTitle: false)
                    Spacer()
                    if model.phase == .ready && model.currentProfile?.id == p.id {
                        Text("Connected").font(.caption).foregroundStyle(Theme.dim)
                    }
                }
            }
            .onDelete { offsets in
                let targets = offsets.map { model.profiles[$0] }
                for p in targets { model.deleteProfile(p) }
            }
        } header: {
            Text("Saved scooters")
        } footer: {
            Text("Swipe left to forget a scooter and remove its key from this iPhone.")
        }
    }

    private var diagnosticsSection: some View {
        Section("Diagnostics") {
            NavigationLink {
                ActivityLogView()
            } label: {
                RowLabel(title: "Activity", subtitle: "Connections and changes sent to the scooter", icon: "list.bullet.rectangle")
            }
            NavigationLink {
                SignInLogView()
            } label: {
                RowLabel(title: "Sign-in log", subtitle: "Xiaomi sign-in steps — no passwords or codes", icon: "doc.text.magnifyingglass")
            }
        }
    }

    private var developerSection: some View {
        Section {
            Toggle(isOn: $model.developerMode) {
                RowLabel(title: "Developer options",
                         subtitle: "Raw property explorer and experimental, unofficial writes.",
                         icon: "hammer")
            }
            .toggleStyle(MonoToggleStyle())
            if model.developerMode {
                NavigationLink {
                    DeveloperView()
                } label: {
                    RowLabel(title: "Developer tools", subtitle: "Read any value · try hidden modes", icon: "terminal")
                }
            }
        } header: {
            Text("Developer")
        } footer: {
            Text("For tinkering with your own scooter. Reads are safe; experimental writes may be refused by the scooter.")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: version)
            NavigationLink {
                ChangelogView()
            } label: {
                RowLabel(title: "Changelog", icon: "doc.text")
            }
            Text("Unsigned build — install with AltStore, SideStore or Sideloadly. Solta5 never touches the firmware.")
                .font(.footnote)
                .foregroundStyle(Theme.dim)
        }
    }

    private func subtitle(_ p: ScooterProfile) -> String? {
        var parts = [String]()
        if let mac = p.mac { parts.append(mac) }
        if let snap = p.snapshot { parts.append(L10n.format("seen %@", Fmt.ago(snap.updated))) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// The Xiaomi account's devices, to fetch (or refresh) a scooter's key.
private struct AccountScreen: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let name = model.pendingDeviceName, model.pendingLtmkHex != nil {
                    Label("Key for \(name) ready — switch the scooter on nearby to connect.", systemImage: "key.fill")
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(14)
                }
                AccountDevicesCard()
                if let err = model.errorText {
                    Label(err, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.bad)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(14)
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Your account")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await model.loadDevices() } } label: {
                    if model.cloudBusy { ProgressView() } else { Image(systemName: "arrow.clockwise") }
                }
                .disabled(model.cloudBusy)
                .accessibilityLabel("Reload")
            }
        }
        .task { if model.cloudDevices.isEmpty { await model.loadDevices() } }
    }
}

private struct ActivityLogView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Group {
            if model.events.isEmpty {
                ContentUnavailableView("Nothing yet", systemImage: "list.bullet.rectangle",
                                       description: Text("Connections and the changes sent to the scooter appear here."))
            } else {
                List(model.events.reversed()) { e in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(e.time).font(.caption.monospaced()).foregroundStyle(Theme.dim)
                        Text(e.message).font(.footnote)
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Theme.background)
        .navigationTitle("Activity")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SignInLogView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Group {
            if model.loginLog.isEmpty {
                ContentUnavailableView("No sign-in yet", systemImage: "doc.text.magnifyingglass",
                                       description: Text("Each step of a Xiaomi sign-in is listed here to help diagnose problems."))
            } else {
                List {
                    Section {
                        ForEach(Array(model.loginLog.enumerated()), id: \.offset) { _, line in
                            Text(line).font(.caption.monospaced()).textSelection(.enabled)
                        }
                    } footer: {
                        Text("No passwords, codes or tokens are recorded here.")
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Theme.background)
        .navigationTitle("Sign-in log")
        .navigationBarTitleDisplayMode(.inline)
    }
}
