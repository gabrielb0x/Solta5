import SwiftUI

@main
struct Solta5App: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = AppModel()
    @StateObject private var appearance = AppearanceStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(appearance)
                .environment(\.appAppearance, appearance.options)
                .tint(appearance.options.accent.color)
                .preferredColorScheme(.dark)
                .onChange(of: appearance.options, initial: true) { _, options in
                    model.configureLiveActivity(options)
                }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    model.setSceneActivity(phase)
                }
        }
    }
}

/// The system Liquid Glass tab bar, minimised while scrolling,
/// with the scooter's live status riding above it as the bottom accessory.
struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.appAppearance) private var appearance
    @State private var settingsPath: [SettingsView.Destination] = []

    var body: some View {
        TabView(selection: $model.tab) {
            ForEach(appearance.navigationTabs) { tab in
                Tab(value: tab.destination) {
                    switch tab.destination {
                    case .home: HomeView()
                    case .scooter: ScooterView()
                    case .trips: TripsView()
                    case .settings: SettingsView(path: $settingsPath)
                    }
                } label: {
                    if appearance.showTabTitles {
                        Label(tab.title, systemImage: tab.icon)
                    } else {
                        Image(systemName: tab.icon)
                    }
                }
                .accessibilityLabel(Text(tab.title), isEnabled: !appearance.showTabTitles)
            }
        }
        .tabBarMinimizeBehavior(appearance.minimizeTabBar ? .onScrollDown : .never)
        .modifier(ScooterAccessoryModifier(model: model, visible: appearance.tabScooterStatus))
        // The system can retain the previous title when a native tab changes to an icon.
        .id(appearance.showTabTitles)
        .fullScreenCover(isPresented: Binding(get: { model.rideMode }, set: { model.setRideMode($0) })) {
            RideModeView().environmentObject(model)
        }
        .sheet(item: $model.pinRequiredDevice) { device in
            SharingPinSheet(device: device).environmentObject(model)
        }
        .alert("Lock the scooter?", isPresented: Binding(
            get: { model.connectionLockRequest != nil },
            set: { if !$0 { model.dismissConnectionLockRequest() } }
        ), presenting: model.connectionLockRequest) { request in
            Button("Lock") { model.confirmConnectionLockRequest(request) }
            Button("Cancel", role: .cancel) { model.cancelConnectionLockRequest() }
        } message: { _ in
            Text("Confirm that the scooter is parked and completely stopped before locking the motor.")
        }
    }
}

/// iOS 26.1 can hide the accessory without rebuilding the TabView.
private struct ScooterAccessoryModifier: ViewModifier {
    @ObservedObject var model: AppModel
    let visible: Bool

    private var enabled: Bool {
        visible && (!model.profiles.isEmpty || model.pendingLtmkHex != nil || model.phase != .idle)
    }

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.tabViewBottomAccessory(isEnabled: enabled) {
                ScooterAccessory(model: model)
            }
        } else {
            content.tabViewBottomAccessory {
                if visible {
                    ScooterAccessory(model: model)
                }
            }
        }
    }
}
