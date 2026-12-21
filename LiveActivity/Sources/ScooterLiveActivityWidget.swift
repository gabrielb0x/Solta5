import ActivityKit
import SwiftUI
import WidgetKit

@main
struct ScooterLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ScooterActivityAttributes.self) { context in
            lockScreen(context)
                .padding()
                .activitySystemActionForegroundColor(.primary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    expandedMetric(context.state.leading, context: context)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    expandedMetric(context.state.trailing, context: context)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Label("Solta5", systemImage: "scooter")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(accent(context.state))
                        Spacer(minLength: 4)
                        if context.isStale {
                            Text("Readings delayed").font(.caption).foregroundStyle(.secondary)
                        } else {
                            expandedMetric(context.state.detail, context: context)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                compactMetric(context.state.leading, context: context)
            } compactTrailing: {
                compactMetric(context.state.trailing, context: context)
            } minimal: {
                Image(systemName: context.isStale ? "clock" : context.state.leading.metric.symbol)
                    .foregroundStyle(accent(context.state))
                    .accessibilityLabel(LocalizedStringKey(context.isStale ? "Readings delayed" : context.state.leading.metric.titleKey))
            }
        }
    }

    private func lockScreen(_ context: ActivityViewContext<ScooterActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Solta5", systemImage: "scooter")
                    .font(.headline)
                Spacer()
                if context.isStale {
                    Label("Readings delayed", systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(alignment: .top, spacing: 12) {
                expandedMetric(context.state.leading, context: context)
                    .frame(maxWidth: .infinity, alignment: .leading)
                expandedMetric(context.state.trailing, context: context)
                    .frame(maxWidth: .infinity, alignment: .leading)
                expandedMetric(context.state.detail, context: context)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func expandedMetric(_ reading: ScooterActivityReading,
                                context: ActivityViewContext<ScooterActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(LocalizedStringKey(reading.metric.titleKey), systemImage: reading.metric.symbol)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(context.isStale ? "—" : reading.numberText())
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .monospacedDigit()
                if !context.isStale, reading.value != nil {
                    Text(reading.unit).font(.caption).foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
        }
        .accessibilityElement(children: .combine)
    }

    private func compactMetric(_ reading: ScooterActivityReading,
                               context: ActivityViewContext<ScooterActivityAttributes>) -> some View {
        HStack(spacing: 3) {
            Image(systemName: reading.metric.symbol)
                .foregroundStyle(accent(context.state))
                .accessibilityHidden(true)
            if context.isStale || reading.value == nil {
                Text("—")
            } else {
                ViewThatFits(in: .horizontal) {
                    Text("\(reading.numberText(compact: true))\(reading.unit == "%" ? "" : " ")\(reading.unit)")
                    Text(reading.numberText(compact: true))
                }
                .monospacedDigit()
            }
        }
        .font(.caption2.weight(.semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LocalizedStringKey(reading.metric.titleKey))
        .accessibilityValue(Text(context.isStale ? "—" : "\(reading.numberText()) \(reading.unit)"))
    }

    private func accent(_ state: ScooterActivityState) -> Color {
        guard let color = state.accent else { return .white }
        return Color(red: color.red, green: color.green, blue: color.blue)
    }
}
