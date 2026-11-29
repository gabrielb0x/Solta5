import SwiftUI

@main
struct Solta5App: App {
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
        }
    }
}

/// The system Liquid Glass tab bar, minimised while scrolling,
/// with the scooter's live status riding above it as the bottom accessory.
struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.appAppearance) private var appearance

    var body: some View {
        TabView(selection: $model.tab) {
            Tab("Home", systemImage: "gauge.with.dots.needle.67percent", value: AppTab.home) {
                HomeView()
            }
            Tab("Scooter", systemImage: "scooter", value: AppTab.scooter) {
                ScooterView()
            }
            Tab("Performance", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.performance) {
                PerformanceView()
            }
            Tab("Trips", systemImage: "road.lanes", value: AppTab.trips) {
                TripsView()
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
        }
        .tabBarMinimizeBehavior(appearance.minimizeTabBar ? .onScrollDown : .never)
        .modifier(ScooterAccessoryModifier(model: model, visible: appearance.tabScooterStatus))
        .fullScreenCover(isPresented: Binding(get: { model.rideMode }, set: { model.setRideMode($0) })) {
            RideModeView().environmentObject(model)
        }
        .sheet(item: $model.pinRequiredDevice) { device in
            SharingPinSheet(device: device).environmentObject(model)
        }
        .onAppear { model.ble.startScan() }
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
