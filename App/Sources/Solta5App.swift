import SwiftUI

@main
struct Solta5App: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .tint(Theme.accent)
                .preferredColorScheme(.dark)
        }
    }
}

/// The system Liquid Glass tab bar: four destinations, minimised while scrolling,
/// with the scooter's live status riding above it as the bottom accessory.
struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        TabView(selection: $model.tab) {
            Tab("Home", systemImage: "gauge.with.dots.needle.67percent", value: AppTab.home) {
                HomeView()
            }
            Tab("Scooter", systemImage: "scooter", value: AppTab.scooter) {
                ScooterView()
            }
            Tab("Trips", systemImage: "road.lanes", value: AppTab.trips) {
                TripsView()
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .modifier(ScooterAccessoryModifier(model: model))
        .fullScreenCover(isPresented: Binding(get: { model.rideMode }, set: { model.setRideMode($0) })) {
            RideModeView().environmentObject(model)
        }
        .sheet(item: $model.pinRequiredDevice) { device in
            SharingPinSheet(device: device).environmentObject(model)
        }
        .onAppear { model.ble.startScan() }
    }
}

/// Shows the status accessory once there is a scooter to talk about. `isEnabled`
/// (iOS 26.1) hides it cleanly; on 26.0 it is always there and says what to do next.
private struct ScooterAccessoryModifier: ViewModifier {
    @ObservedObject var model: AppModel

    private var enabled: Bool {
        !model.profiles.isEmpty || model.pendingLtmkHex != nil || model.phase != .idle
    }

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.tabViewBottomAccessory(isEnabled: enabled) {
                ScooterAccessory(model: model)
            }
        } else {
            content.tabViewBottomAccessory {
                ScooterAccessory(model: model)
            }
        }
    }
}
