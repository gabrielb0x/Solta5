import Charts
import Solta5Core
import SwiftUI

struct PerformanceView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dynamicTypeSize) private var dynamicType

    var body: some View {
        NavigationStack {
            ScrollView {
                GlassEffectContainer(spacing: 8) {
                    VStack(spacing: 14) {
                        if model.phase == .ready { liveReadings }
                        PerformanceSessionView(
                            history: model.performanceHistory,
                            phase: model.phase,
                            speedUnit: model.speedUnit,
                            speedMultiplier: Catalog.unitMultiplier(model.imperial ? 0 : 1),
                            openHome: { model.tab = .home }
                        )
                        if model.phase == .ready {
                            LivePowerCard(
                                live: model.liveTelemetry,
                                showsPower: false,
                                showsElectrical: true,
                                showsHeating: true
                            )
                        }
                    }
                    .frame(maxWidth: 680)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(Theme.background)
            .navigationTitle("Performance")
        }
    }

    private var liveReadings: some View {
        let layout = dynamicType >= .xxxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 14))
        return VStack(alignment: .leading, spacing: 10) {
            Label("Live readings", systemImage: "dot.radiowaves.left.and.right")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            layout {
                LiveSpeedValue(live: model.liveTelemetry, unit: model.speedUnit)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LiveWattsValue(live: model.liveTelemetry)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct PerformanceSessionView: View {
    @ObservedObject var history: PerformanceHistory
    let phase: AppModel.Phase
    let speedUnit: String
    let speedMultiplier: Double
    let openHome: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.appAppearance) private var appearance
    @AppStorage(ChartSmoothingLevel.preferenceKey) private var smoothing: ChartSmoothingLevel = .off
    @State private var metric: TrendMetric = .power
    @State private var window: TrendWindow = .all
    @State private var historyStart: Double?
    @State private var selectedSeconds: Double?

    var body: some View {
        let snapshot = history.snapshot
        Group {
            if snapshot.samples.isEmpty {
                emptySession
            } else {
                VStack(spacing: 14) {
                    trend(for: snapshot.samples)
                    peaks(for: snapshot)
                }
            }
        }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .ready { showLatest() }
        }
        .onChange(of: window) { previous, next in
            guard let length = next.length else {
                historyStart = nil
                return
            }
            if let selectedSeconds {
                historyStart = selectedSeconds - length / 2
            } else if let historyStart, let previousLength = previous.length {
                self.historyStart = historyStart + (previousLength - length) / 2
            }
        }
    }

    @ViewBuilder
    private var emptySession: some View {
        if phase == .ready || phase == .connecting || phase == .login {
            HStack(alignment: .top, spacing: 12) {
                ProgressView()
                VStack(alignment: .leading, spacing: 4) {
                    Text(phase == .ready ? L10n.text("Collecting readings") : L10n.text("Connecting to scooter"))
                        .font(.headline)
                    Text("The trend appears as readings arrive.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        } else {
            ContentUnavailableView {
                Label("No performance readings", systemImage: "chart.xyaxis.line")
            } description: {
                Text("Connect your scooter to see power, average speed and motor heating estimates.")
            } actions: {
                Button("Open Home", action: openHome).glassButton(prominent: true)
            }
            .padding(.top, 28)
        }
    }

    private func trend(for samples: [PerformanceSample]) -> some View {
        let points = trendPoints(samples)
        let unit = metric.unit(speedUnit: speedUnit)
        return VStack(alignment: .leading, spacing: 13) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Recent trend")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(phase == .ready ? L10n.text("This connection") : L10n.text("Last connection"))
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
            }
            if dynamicType.isAccessibilitySize {
                metricPicker.pickerStyle(.menu)
            } else {
                metricPicker.pickerStyle(.segmented)
            }
            if points.isEmpty {
                Label("No recent readings for this metric", systemImage: "clock")
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
                    .frame(maxWidth: .infinity, minHeight: 104)
            } else if let first = samples.first, let last = samples.last {
                let timeDomain = first.elapsedSeconds...max(last.elapsedSeconds, first.elapsedSeconds + 10)
                let selected = selectedPoint(in: points)
                trendControls
                chartViewport(points, selected: selected, timeDomain: timeDomain)
                if let point = selected ?? points.last {
                    HStack {
                        Text(selected.map { L10n.format("At %@", elapsedText($0.elapsedSeconds)) } ?? L10n.text("Latest sample"))
                            .foregroundStyle(Theme.dim)
                        Spacer(minLength: 8)
                        Text("\(formatted(point.value)) \(unit)")
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                    .font(.footnote)
                    .accessibilityElement(children: .combine)
                }
            }
            Text(metric.caption)
                .font(.caption)
                .foregroundStyle(Theme.dim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var metricPicker: some View {
        Picker("Trend metric", selection: $metric) {
            ForEach(TrendMetric.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .onChange(of: metric) { _, _ in selectedSeconds = nil }
    }

    private var trendControls: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text("Chart smoothing").font(.caption).foregroundStyle(Theme.dim).accessibilityHidden(true)
                Picker("Chart smoothing", selection: $smoothing) {
                    ForEach(ChartSmoothingLevel.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Chart window").font(.caption).foregroundStyle(Theme.dim).accessibilityHidden(true)
                Picker("Chart window", selection: $window) {
                    ForEach(TrendWindow.allCases) { window in
                        Text(window.title).tag(window)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
        }
    }

    @ViewBuilder
    private func chartViewport(_ points: [TrendPoint], selected: TrendPoint?, timeDomain: ClosedRange<Double>) -> some View {
        if let length = window.length, timeDomain.upperBound - timeDomain.lowerBound > length {
            chart(points, selected: selected, timeDomain: timeDomain)
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: length)
                .chartScrollPosition(x: scrollPosition(in: timeDomain, length: length))
                .chartGesture { proxy in
                    SpatialTapGesture().onEnded { value in proxy.selectXValue(at: value.location.x) }
                }
            HStack {
                Text("Swipe to browse earlier readings.")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
                Spacer(minLength: 8)
                Button("Latest", action: showLatest)
                    .glassButton()
                    .disabled(historyStart == nil && selectedSeconds == nil)
                    .accessibilityLabel("Show latest readings")
            }
        } else {
            chart(points, selected: selected, timeDomain: timeDomain)
        }
    }

    private func scrollPosition(in domain: ClosedRange<Double>, length: Double) -> Binding<Double> {
        let latestStart = domain.upperBound - length
        let safeStart = domain.lowerBound...latestStart
        func clamp(_ position: Double) -> Double {
            min(safeStart.upperBound, max(safeStart.lowerBound, position))
        }
        return Binding {
            clamp(self.historyStart ?? latestStart)
        } set: { position in
            guard position.isFinite else { return }
            let start = clamp(position)
            // A nil offset follows the newest reading. Scrolling away pins an absolute time.
            guard abs(start - clamp(self.historyStart ?? latestStart)) > 0.05 else { return }
            self.historyStart = latestStart - start <= 0.25 ? nil : start
            if let selectedSeconds = self.selectedSeconds, !(start...(start + length)).contains(selectedSeconds) {
                self.selectedSeconds = nil
            }
        }
    }

    private func showLatest() {
        historyStart = nil
        selectedSeconds = nil
    }

    private func chart(
        _ points: [TrendPoint], selected: TrendPoint?, timeDomain: ClosedRange<Double>
    ) -> some View {
        let upperBound = max(metric.minimumScale, (points.map(\.value).max() ?? 0) * 1.08)
        let description = metric.description
        let elapsed = L10n.text("Elapsed seconds")
        let segment = L10n.text("Segment")
        let selectedTime = L10n.text("Selected time")
        let line = smoothedLine(points)
        return Chart {
            ForEach(line) { point in
                LineMark(
                    x: .value(elapsed, point.elapsedSeconds),
                    y: .value(description, point.value),
                    series: .value(segment, point.segment)
                )
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                .foregroundStyle(appearance.accent.color)
            }
            ForEach(points) { point in
                PointMark(
                    x: .value(elapsed, point.elapsedSeconds),
                    y: .value(description, point.value)
                )
                .symbolSize(8)
                .foregroundStyle(appearance.accent.color.opacity(smoothing == .off ? 1 : 0.3))
                .accessibilityHidden(true)
            }
            if let selected {
                RuleMark(x: .value(selectedTime, selected.elapsedSeconds))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .foregroundStyle(Theme.dim)
                    .accessibilityHidden(true)
                PointMark(
                    x: .value(selectedTime, selected.elapsedSeconds),
                    y: .value(description, selected.value)
                )
                .symbolSize(42)
                .foregroundStyle(appearance.accent.color)
                .accessibilityHidden(true)
            }
        }
        .chartXScale(domain: timeDomain)
        .chartYScale(domain: 0...upperBound)
        .chartXSelection(value: $selectedSeconds)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { tick in
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel {
                    if let seconds = tick.as(Double.self) {
                        Text(elapsedText(seconds))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) {
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel()
            }
        }
        .frame(height: dynamicType.isAccessibilitySize ? 204 : 160)
        .accessibilityLabel(L10n.format("%@ over the connection, in %@", description, metric.unit(speedUnit: speedUnit)))
    }

    private func smoothedLine(_ points: [TrendPoint]) -> [TrendPoint] {
        guard smoothing != .off else { return points }
        let width = smoothing.window
        let samples = points.map { ChartSmoothing.Point(time: $0.elapsedSeconds, value: $0.value, segment: $0.segment) }
        let values = ChartSmoothing.values(for: samples, window: width, maximumGap: 3, mode: .causal)
        return zip(points, values).map { point, value in
            TrendPoint(elapsedSeconds: point.elapsedSeconds, value: value ?? point.value, segment: point.segment)
        }
    }

    private func peaks(for snapshot: PerformanceSnapshot) -> some View {
        let layout = dynamicType >= .xxxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return VStack(alignment: .leading, spacing: 12) {
            Text("Connection peaks")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            layout {
                MetricTile(title: L10n.text("Battery power"), value: Fmt.whole(snapshot.peakBatteryWatts), unit: "W")
                MetricTile(
                    title: L10n.text("Average speed"),
                    value: appearance.speedPrecision.format(
                        snapshot.peakAverageSpeedKph.map { $0 * speedMultiplier }, ride: false
                    ),
                    unit: speedUnit
                )
                MetricTile(title: L10n.text("Est. temp. rise"), value: Fmt.num(snapshot.peakTemperatureRiseCelsius), unit: "°C")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func trendPoints(_ samples: [PerformanceSample]) -> [TrendPoint] {
        var points: [TrendPoint] = []
        points.reserveCapacity(samples.count)
        var segment = 0
        var previousTime: Double?
        for sample in samples {
            guard let value = metric.value(sample, speedMultiplier: speedMultiplier), value.isFinite else {
                previousTime = nil
                continue
            }
            if previousTime.map({ sample.elapsedSeconds - $0 > 3 }) ?? true {
                segment += 1
            }
            points.append(TrendPoint(elapsedSeconds: sample.elapsedSeconds, value: value, segment: segment))
            previousTime = sample.elapsedSeconds
        }
        return points
    }

    private func selectedPoint(in points: [TrendPoint]) -> TrendPoint? {
        guard let selectedSeconds,
              let nearest = points.min(by: {
                  abs($0.elapsedSeconds - selectedSeconds) < abs($1.elapsedSeconds - selectedSeconds)
              }),
              abs(nearest.elapsedSeconds - selectedSeconds) <= 1.5 else { return nil }
        return nearest
    }

    private func formatted(_ value: Double) -> String {
        switch metric {
        case .power: Fmt.whole(value)
        case .speed: appearance.speedPrecision.format(value, ride: false)
        case .heating: Fmt.num(value)
        }
    }

    private func elapsedText(_ seconds: Double) -> String {
        Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond))
    }
}

private struct TrendPoint: Identifiable {
    let elapsedSeconds: Double
    let value: Double
    let segment: Int
    var id: Double { elapsedSeconds }
}

private enum TrendWindow: CaseIterable, Hashable, Identifiable {
    case all, minute, halfMinute, tenSeconds

    var id: Self { self }
    var title: LocalizedStringKey {
        switch self {
        case .all: "All"
        case .minute: "1 min"
        case .halfMinute: "30 s"
        case .tenSeconds: "10 s"
        }
    }

    var length: Double? {
        switch self {
        case .all: nil
        case .minute: 60
        case .halfMinute: 30
        case .tenSeconds: 10
        }
    }
}

private enum TrendMetric: String, CaseIterable, Identifiable {
    case power = "Power"
    case speed = "Speed"
    case heating = "Heating"

    var id: Self { self }
    var title: String { L10n.text(rawValue) }

    var description: String {
        switch self {
        case .power: L10n.text("Battery power magnitude")
        case .speed: L10n.text("Average speed")
        case .heating: L10n.text("Estimated temperature rise")
        }
    }

    var caption: String {
        switch self {
        case .power: L10n.text("Electrical power at the battery, shown as a magnitude.")
        case .speed: L10n.text("The scooter estimates average speed from distance and time.")
        case .heating: L10n.text("Estimated increase above the model’s temperature baseline.")
        }
    }

    var minimumScale: Double { self == .power ? 20 : 2 }

    func unit(speedUnit: String) -> String {
        switch self {
        case .power: "W"
        case .speed: speedUnit
        case .heating: "°C"
        }
    }

    func value(_ sample: PerformanceSample, speedMultiplier: Double) -> Double? {
        switch self {
        case .power: sample.batteryWatts.map { abs($0) }
        case .speed: sample.averageSpeedKph.map { $0 * speedMultiplier }
        case .heating: sample.temperatureRiseCelsius
        }
    }
}
