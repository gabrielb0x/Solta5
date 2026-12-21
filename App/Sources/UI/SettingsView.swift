import Solta5Core
import SwiftUI
import UIKit

struct SettingsView: View {
    enum Destination: Hashable { case appearance }

    @Environment(\.openURL) private var openURL
    @Binding var path: [Destination]

    var body: some View {
        NavigationStack(path: $path) {
            SettingsPage("Settings") {
                Section("App") {
                    NavigationLink(value: Destination.appearance) {
                        RowLabel(title: "Appearance & Display", icon: "paintpalette")
                    }
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        RowLabel(title: "App language", subtitle: "Choose English or French in iOS Settings.", icon: "globe")
                    }
                }
                Section("Scooter") {
                    NavigationLink {
                        ConnectionSettingsView()
                    } label: {
                        RowLabel(title: "Connection", icon: "antenna.radiowaves.left.and.right")
                    }
                    NavigationLink {
                        RideSettingsView()
                    } label: {
                        RowLabel(title: "Ride settings", icon: "road.lanes")
                    }
                    NavigationLink {
                        ScooterAccountSettingsView()
                    } label: {
                        RowLabel(title: "Scooters & account", icon: "person.crop.circle")
                    }
                    NavigationLink {
                        SecuritySettingsView()
                    } label: {
                        RowLabel(title: "Security", icon: "lock.shield")
                    }
                }
                Section {
                    NavigationLink {
                        ChangelogView()
                    } label: {
                        RowLabel(title: "Changelog", icon: "doc.text")
                    }
                    NavigationLink {
                        DiagnosticsSettingsView()
                    } label: {
                        RowLabel(title: "Diagnostics", icon: "stethoscope")
                    }
                    LabeledContent("Version", value: version)
                } header: {
                    Text("About")
                } footer: {
                    Text("Unsigned build — install with AltStore, SideStore or Sideloadly. Solta5 never touches the firmware.")
                }
            }
            .navigationDestination(for: Destination.self) { destination in
                switch destination {
                case .appearance: AppearanceSettingsView()
                }
            }
        }
    }

    private var version: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}

private struct SettingsPage<Content: View>: View {
    let title: LocalizedStringKey
    let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        Form { content }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(title)
    }
}

private struct ConnectionSettingsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        SettingsPage("Connection") {
            Section {
                Toggle(isOn: $model.autoConnect) {
                    RowLabel(title: "Connect automatically",
                             subtitle: "As soon as your scooter is on nearby, and again if the link drops.",
                             icon: "antenna.radiowaves.left.and.right")
                }
                Toggle(isOn: $model.autoLockRequest) {
                    RowLabel(title: "Request lock on connect",
                             subtitle: "Ask to lock the parked scooter when a foreground connection is established.",
                             icon: "lock.shield")
                }
                Toggle(isOn: $model.livePush) {
                    RowLabel(title: "Live updates",
                             subtitle: "Shows updates from scooter notifications between Bluetooth reads.",
                             icon: "bolt.horizontal")
                }
                Toggle(isOn: $model.backgroundReadings) {
                    RowLabel(title: "Background readings",
                             subtitle: "Refreshes live readings when iOS lets Solta5 run in the background.",
                             icon: "moon.zzz")
                }
            }
            Section {
                Picker(selection: Binding(get: { model.autoUnlockProfileID }, set: model.setAutoUnlockProfileID)) {
                    Text("Off").tag(String?.none)
                    ForEach(model.profiles) { profile in
                        Text(profile.name).tag(Optional(profile.id))
                    }
                } label: {
                    RowLabel(title: "Automatic unlock on connect", icon: "lock.open")
                }
                .disabled(model.hasPin || model.profiles.isEmpty)
            } footer: {
                if model.hasPin {
                    Text("Your unlock PIN takes priority over automatic unlocking.")
                } else if model.profiles.isEmpty {
                    Text("Connect to your scooter once before enabling automatic unlock.")
                } else {
                    Text("Choose a saved scooter to unlock it automatically after a successful foreground connection while parked.")
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct RideSettingsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        SettingsPage("Ride settings") {
            Section {
                Toggle(isOn: $model.autoRideCapture) {
                    RowLabel(title: "Automatic ride capture",
                             subtitle: "Temporarily records rides so you can keep or discard them afterward.",
                             icon: "record.circle")
                }
                Toggle(isOn: $model.autoCruise) {
                    RowLabel(title: "Cruise control on connect",
                             subtitle: "Switches cruise control on every time the phone connects.",
                             icon: "gauge.with.dots.needle.50percent")
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SecuritySettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSetPin = false

    var body: some View {
        SettingsPage("Security") {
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
            } footer: {
                Text("Solta5 asks for the PIN before unlocking the scooter. Locking never needs it.")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showSetPin) { SetPinSheet() }
    }
}

private struct ScooterAccountSettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var showLogin = false
    @State private var showManual = false
    @State private var confirmSignOut = false

    var body: some View {
        SettingsPage("Scooters & account") {
            scootersSection
            accountSection
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLogin) { LoginSheet() }
        .sheet(isPresented: $showManual) { ManualKeySheet() }
        .confirmationDialog("Sign out of Xiaomi?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { model.logOutCloud() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your saved scooters keep working — signing in is only needed to add one or refresh its key.")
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
            if model.profiles.isEmpty {
                Text("No saved scooters").foregroundStyle(Theme.dim)
            } else {
                ForEach(model.profiles) { profile in
                    HStack {
                        RowLabel(title: profile.name, subtitle: subtitle(profile), icon: "scooter", localizesTitle: false)
                        Spacer()
                        if model.phase == .ready && model.currentProfile?.id == profile.id {
                            Text("Connected").font(.caption).foregroundStyle(Theme.dim)
                        }
                    }
                }
                .onDelete { offsets in
                    let profiles = model.profiles
                    for index in offsets { model.deleteProfile(profiles[index]) }
                }
            }
        } header: {
            Text("Saved scooters")
        } footer: {
            if !model.profiles.isEmpty {
                Text("Swipe left to forget a scooter and remove its key from this iPhone.")
            }
        }
    }

    private func subtitle(_ profile: ScooterProfile) -> String? {
        var parts = [String]()
        if let mac = profile.mac { parts.append(mac) }
        if let snap = profile.snapshot { parts.append(L10n.format("seen %@", Fmt.ago(snap.updated))) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private struct DiagnosticsSettingsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        SettingsPage("Diagnostics") {
            diagnosticsSection
            developerSection
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var diagnosticsSection: some View {
        Section {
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
