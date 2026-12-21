import ActivityKit
import SwiftUI

struct LiveActivitySettingsView: View {
    @EnvironmentObject private var appearance: AppearanceStore
    @State private var activitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled

    var body: some View {
        Form {
            Section {
                Toggle("Show Live Activity", isOn: $appearance.options.liveActivityPreferences.enabled)
                if !activitiesAllowed {
                    Label("Live Activities are disabled in iOS settings.", systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Shows scooter readings on the Lock Screen and Dynamic Island while connected. Background updates depend on iOS.")
            }
            Section("Displayed readings") {
                metricPicker("Left", selection: $appearance.options.liveActivityPreferences.leading)
                metricPicker("Right", selection: $appearance.options.liveActivityPreferences.trailing)
                metricPicker("Expanded view", selection: $appearance.options.liveActivityPreferences.detail)
                Toggle("Use app accent", isOn: $appearance.options.liveActivityPreferences.useAppAccent)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Dynamic Island")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let authorization = ActivityAuthorizationInfo()
            activitiesAllowed = authorization.areActivitiesEnabled
            for await allowed in authorization.activityEnablementUpdates {
                activitiesAllowed = allowed
            }
        }
    }

    private func metricPicker(_ title: LocalizedStringKey,
                              selection: Binding<ScooterActivityMetric>) -> some View {
        Picker(title, selection: selection) {
            ForEach(ScooterActivityMetric.allCases) { metric in
                Label(L10n.text(metric.titleKey), systemImage: metric.symbol)
                    .tag(metric)
            }
        }
    }
}
