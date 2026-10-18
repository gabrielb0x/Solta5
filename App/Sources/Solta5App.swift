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

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Theme.background
            Group {
                if model.phase == .ready {
                    DashboardView()
                } else {
                    ConnectView()
                }
            }
            .transition(.opacity)

            if !model.rideMode {
                VStack {
                    Spacer()
                    GlassNavBar(current: showSettings ? .settings : .scooter) { tab in
                        showSettings = (tab == .settings)
                    }
                    .padding(.bottom, 8)
                }
                .zIndex(5)
            }

            if model.rideMode {
                RideModeView()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: model.phase)
        .animation(.easeInOut(duration: 0.35), value: model.rideMode)
        .sheet(isPresented: $showSettings) { SettingsSheet() }
    }
}
