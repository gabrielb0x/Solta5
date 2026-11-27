import SwiftUI

struct AppearanceSettingsView: View {
    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        Form {
            preview
            Section("Look") {
                Picker("Accent color", selection: $appearance.options.accent) {
                    ForEach(AppAppearance.Accent.allCases) { accent in
                        Label {
                            Text(accent.title)
                        } icon: {
                            Image(systemName: "circle.fill").foregroundStyle(accent.color)
                        }
                        .tag(accent)
                    }
                }
                Picker("Background", selection: $appearance.options.backdrop) {
                    ForEach(AppAppearance.Backdrop.allCases) { backdrop in
                        Text(backdrop.title).tag(backdrop)
                    }
                }
                Picker("Liquid Glass", selection: $appearance.options.glass) {
                    ForEach(AppAppearance.GlassTreatment.allCases) { glass in
                        Text(glass.title).tag(glass)
                    }
                }
                Picker("Speed precision", selection: $appearance.options.speedPrecision) {
                    ForEach(AppAppearance.SpeedPrecision.allCases) { precision in
                        Text(precision.title).tag(precision)
                    }
                }
            }
            Section("Home dashboard") {
                Picker("Battery display", selection: $appearance.options.batteryGauge) {
                    ForEach(AppAppearance.BatteryGauge.allCases) { gauge in
                        Text(gauge.title).tag(gauge)
                    }
                }
                Toggle("Battery power", isOn: $appearance.options.dashboardPower)
                Toggle("Voltage and current", isOn: $appearance.options.dashboardElectrical)
                Toggle("Estimated motor heating", isOn: $appearance.options.dashboardHeating)
                Toggle("Trip summary", isOn: $appearance.options.dashboardTrip)
            }
            Section("Ride mode") {
                Toggle("Battery power", isOn: $appearance.options.ridePower)
                Toggle("Estimated motor heating", isOn: $appearance.options.rideHeating)
                Toggle("Range and trip details", isOn: $appearance.options.rideTrip)
            }
            Section("Tab bar") {
                Toggle("Scooter status", isOn: $appearance.options.tabScooterStatus)
                Toggle("Minimize while scrolling", isOn: $appearance.options.minimizeTabBar)
            }
            Section {
                Button("Restore appearance defaults") {
                    appearance.options = AppAppearance()
                }
                .disabled(appearance.options == AppAppearance())
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Appearance & Display")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var preview: some View {
        Section("Preview") {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    SpeedReading(value: 18.6, unit: "km/h")
                    Spacer(minLength: 8)
                    DashboardBattery(charge: 72, charging: false)
                }
                VStack(alignment: .leading, spacing: 16) {
                    SpeedReading(value: 18.6, unit: "km/h")
                    DashboardBattery(charge: 72, charging: false)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)
        }
    }
}
