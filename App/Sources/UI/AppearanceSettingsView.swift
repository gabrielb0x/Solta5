import CoreGraphics
import SwiftUI

struct AppearanceSettingsView: View {
    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        Form {
            preview
            Section {
                Picker("Accent preset", selection: $appearance.options.accent) {
                    ForEach(AppAppearance.Accent.Preset.allCases) { preset in
                        Label {
                            Text(preset.title)
                        } icon: {
                            Image(systemName: "circle.fill").foregroundStyle(preset.rgb.color)
                        }
                        .tag(AppAppearance.Accent.preset(preset))
                    }
                    if case .custom = appearance.options.accent {
                        Text("Custom").tag(appearance.options.accent)
                    }
                }
                ColorPicker("Custom accent", selection: customAccent, supportsOpacity: false)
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
                if appearance.options.glass == .tinted {
                    VStack(alignment: .leading, spacing: 6) {
                        LabeledContent("Tint strength", value: appearance.options.glassTintOpacity.formatted(.percent))
                        Slider(
                            value: $appearance.options.glassTintOpacity,
                            in: AppAppearance.glassTintRange,
                            step: 0.01
                        )
                            .accessibilityLabel("Tint strength")
                    }
                }
                Picker("Speed precision", selection: $appearance.options.speedPrecision) {
                    ForEach(AppAppearance.SpeedPrecision.allCases) { precision in
                        Text(precision.title).tag(precision)
                    }
                }
            } header: {
                Text("Look")
            } footer: {
                Text("Text and icons adjust for contrast. Tinted glass uses your chosen RGB color.")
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
                NavigationLink("Tab order") { TabOrderSettingsView() }
                Toggle("Show tab titles", isOn: $appearance.options.showTabTitles)
                Toggle("Scooter status", isOn: $appearance.options.tabScooterStatus)
                Toggle("Minimize while scrolling", isOn: $appearance.options.minimizeTabBar)
            }
            Section {
                NavigationLink("Dynamic Island") { LiveActivitySettingsView() }
            } header: {
                Text("Live Activities")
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

    private var customAccent: Binding<CGColor> {
        Binding(
            get: { appearance.options.accent.rgb.cgColor },
            set: { color in
                if let rgb = AppAppearance.Accent.RGB(color) {
                    appearance.options.accent = .custom(rgb)
                }
            }
        )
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

private struct TabOrderSettingsView: View {
    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        List {
            Section {
                ForEach(appearance.options.navigationTabs) { tab in
                    Label(tab.title, systemImage: tab.icon)
                }
                .onMove { offsets, destination in
                    appearance.options.moveTabs(from: offsets, to: destination)
                }
            } footer: {
                Text("Drag the handles to change the order of the tab bar.")
            }
        }
        .environment(\.editMode, .constant(.active))
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Tab order")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Reset") { appearance.options.resetTabOrder() }
                    .disabled(appearance.options.navigationTabs == AppAppearance.NavigationTab.allCases)
            }
        }
    }
}
