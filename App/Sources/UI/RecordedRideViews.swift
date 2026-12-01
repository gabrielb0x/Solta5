import Charts
import Solta5Core
import SwiftUI

struct RecordedRidesCard: View {
    @ObservedObject var archive: RideArchiveController
    let connected: Bool
    let start: () -> Void
    let stop: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GroupTitle(title: "Ride recordings", detail: nil)
            VStack(alignment: .leading, spacing: 14) {
                recordingControls
                if let error = archive.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(Theme.warn)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Divider()
                if let latest = archive.recordings.first {
                    NavigationLink {
                        RecordedRideDetailView(archive: archive, summary: latest)
                    } label: {
                        RecordedRideRow(summary: latest)
                    }
                    .buttonStyle(.plain)

                    if archive.recordings.count > 1 {
                        NavigationLink {
                            RecordedRideArchiveView(archive: archive)
                        } label: {
                            Label("View all recordings", systemImage: "list.bullet.rectangle")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .glassButton()
                    }
                } else {
                    Text("Saved recordings appear here and can be reopened offline.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }

    @ViewBuilder
    private var recordingControls: some View {
        switch archive.recordingState {
        case .idle:
            Button(action: start) {
                Label("Start recording", systemImage: "record.circle")
            }
            .glassButton(prominent: true)
            .disabled(!connected)
            if !connected {
                Text("Connect your scooter to start recording.")
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
            }
        case .starting:
            ProgressView("Starting recording…")
        case .recording:
            Label("Recording", systemImage: "record.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.bad)
            Text("Readings are saved as the phone receives them, including in the background when iOS delivers Bluetooth updates.")
                .font(.footnote)
                .foregroundStyle(Theme.dim)
            stopButton
        case .paused:
            Label("Recording paused", systemImage: "pause.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.warn)
            Text("Reconnect to resume or save the readings collected so far.")
                .font(.footnote)
                .foregroundStyle(Theme.dim)
            stopButton
        case .saving:
            ProgressView("Saving recording…")
        }
    }

    private var stopButton: some View {
        Button(action: stop) {
            Label("Stop and save", systemImage: "stop.circle")
        }
        .glassButton(prominent: true)
    }
}

private struct RecordedRideArchiveView: View {
    @ObservedObject var archive: RideArchiveController

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(archive.recordings) { summary in
                    NavigationLink {
                        RecordedRideDetailView(archive: archive, summary: summary)
                    } label: {
                        RecordedRideRow(summary: summary)
                            .card(14)
                    }
                    .buttonStyle(.plain)
                }
                if archive.recordings.isEmpty {
                    ContentUnavailableView("No recordings", systemImage: "list.bullet.rectangle")
                }
            }
            .frame(maxWidth: 680)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Ride recordings")
        .background(Theme.background)
    }
}

private struct RecordedRideRow: View {
    let summary: RideArchiveSummary

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform.path")
                .foregroundStyle(Theme.dim)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(summary.startedAt, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                    .font(.headline)
                Text("\(summary.sampleCount.formatted()) readings · \(RecordedRideFormatting.duration(summary))")
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
                if summary.isInterrupted {
                    Label("Recovered recording", systemImage: "arrow.clockwise.circle")
                        .font(.caption)
                        .foregroundStyle(Theme.warn)
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.dim)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct RecordedRideDetailView: View {
    private enum Content {
        case loading
        case loaded(RideRecording, [RecordedRideMetric])
        case failed
    }

    let archive: RideArchiveController
    let summary: RideArchiveSummary
    @State private var content: Content = .loading
    @State private var loadAttempt = 0

    var body: some View {
        Group {
            switch content {
            case .loading:
                ProgressView("Opening recording…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded(let ride, let metrics):
                rideDetails(ride, metrics: metrics)
            case .failed:
                ContentUnavailableView {
                    Label("Recording unavailable", systemImage: "exclamationmark.triangle")
                } description: {
                    Text("The saved readings could not be opened.")
                } actions: {
                    Button("Try again") { loadAttempt += 1 }
                        .glassButton(prominent: true)
                }
            }
        }
        .navigationTitle("Recorded ride")
        .navigationBarTitleDisplayMode(.inline)
        .background(Theme.background)
        .task(id: loadAttempt) { await load() }
    }

    private func rideDetails(_ ride: RideRecording, metrics: [RecordedRideMetric]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(ride.summary.startedAt, format: .dateTime.weekday(.wide).day().month(.wide).year())
                        .font(.headline)
                    Text("\(RecordedRideFormatting.duration(ride.summary)) · \(ride.samples.count.formatted()) readings")
                        .font(.subheadline)
                        .foregroundStyle(Theme.dim)
                    if ride.summary.isInterrupted {
                        Label("Recovered from an interrupted recording", systemImage: "arrow.clockwise.circle")
                            .font(.footnote)
                            .foregroundStyle(Theme.warn)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()

                if ride.samples.isEmpty {
                    ContentUnavailableView("No readings saved", systemImage: "waveform.path")
                } else {
                    if !metrics.isEmpty {
                        RecordedRideTrendView(ride: ride, metrics: metrics)
                    }
                    NavigationLink {
                        RecordedRideSamplesView(ride: ride)
                    } label: {
                        Label("Browse all readings", systemImage: "list.bullet.rectangle")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .glassButton(prominent: true)
                }
            }
            .frame(maxWidth: 680)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
    }

    @MainActor
    private func load() async {
        content = .loading
        do {
            let ride = try await archive.loadRide(id: summary.id)
            let samples = ride.samples
            let job = Task.detached(priority: .userInitiated) {
                RecordedRideMetric.available(in: samples)
            }
            let metrics = await withTaskCancellationHandler {
                await job.value
            } onCancel: {
                job.cancel()
            }
            guard !Task.isCancelled else { return }
            content = .loaded(ride, metrics)
        } catch {
            if !Task.isCancelled { content = .failed }
        }
    }
}

private enum RecordedRideMetric: Hashable, Sendable {
    case watts
    case averageSpeed
    case heatLoss
    case temperatureRise
    case property(key: String, unit: String?)

    var title: String {
        switch self {
        case .watts: return "Battery power"
        case .averageSpeed: return "Average speed"
        case .heatLoss: return "Estimated heat loss"
        case .temperatureRise: return "Estimated temperature rise"
        case .property(let key, _): return Catalog.labels[key] ?? "Property \(key)"
        }
    }

    var unit: String? {
        switch self {
        case .watts, .heatLoss: return "W"
        case .averageSpeed: return "km/h"
        case .temperatureRise: return "°C"
        case .property(_, let unit): return unit
        }
    }

    var optionLabel: String {
        var label = title
        if case .property(let key, _) = self { label += " · \(key)" }
        if let unit { label += " (\(unit))" }
        return label
    }

    func value(in sample: RideTelemetrySample) -> Double? {
        switch self {
        case .watts: return sample.derived?.batteryWatts
        case .averageSpeed: return sample.derived?.averageSpeedKph
        case .heatLoss: return sample.derived?.estimatedHeatLossWatts
        case .temperatureRise: return sample.derived?.estimatedTemperatureRiseCelsius
        case .property(let key, let unit):
            guard sample.propertyKey == key, sample.unit == unit else { return nil }
            return sample.normalizedNumber
        }
    }

    static func available(in samples: [RideTelemetrySample]) -> [Self] {
        let derived: [Self] = [.watts, .averageSpeed, .heatLoss, .temperatureRise]
        var available = Set<Self>()
        var properties = Set<Self>()
        for (index, sample) in samples.enumerated() {
            if index.isMultiple(of: 1_024), Task.isCancelled { break }
            if Catalog.sensitive.contains(sample.propertyKey) { continue }
            if sample.normalizedNumber?.isFinite == true {
                properties.insert(.property(key: sample.propertyKey, unit: sample.unit))
            }
            if available.count < derived.count, sample.derived != nil {
                for metric in derived where metric.value(in: sample)?.isFinite == true {
                    available.insert(metric)
                }
            }
        }
        return derived.filter { available.contains($0) } + properties.sorted {
            $0.optionLabel.localizedStandardCompare($1.optionLabel) == .orderedAscending
        }
    }
}

private struct RecordedRidePlot: Sendable {
    struct Point: Identifiable, Sendable {
        let id: Int
        let elapsed: TimeInterval
        let value: Double
        let segment: Int
    }

    let metric: RecordedRideMetric
    let points: [Point]
    let duration: TimeInterval

    /// Keep up to four readings per bucket, including extrema, for long rides.
    /// The full telemetry remains available through the reading browser.
    static func make(metric: RecordedRideMetric, samples: [RideTelemetrySample], startedAt: Date) -> Self {
        let bucketSize = max(1, (samples.count + 119) / 120)
        var points: [Point] = []
        var bucket: Bucket?
        var previousElapsed: TimeInterval?
        var duration: TimeInterval = 0
        var segment = 0

        for (index, sample) in samples.enumerated() {
            if index.isMultiple(of: 1_024), Task.isCancelled { break }
            if index.isMultiple(of: bucketSize), let completed = bucket {
                points.append(contentsOf: completed.points)
                bucket = nil
            }
            let elapsed = max(0, sample.recordedAt.timeIntervalSince(startedAt))
            duration = max(duration, elapsed)
            guard let value = metric.value(in: sample), value.isFinite else { continue }
            if let previousElapsed, elapsed < previousElapsed || elapsed - previousElapsed > 10 { segment += 1 }
            previousElapsed = elapsed
            let point = Point(id: index, elapsed: elapsed, value: value, segment: segment)
            if bucket == nil {
                bucket = Bucket(point)
            } else {
                bucket?.add(point)
            }
        }
        if let bucket { points.append(contentsOf: bucket.points) }
        return Self(metric: metric, points: points, duration: duration)
    }

    private struct Bucket {
        let first: Point
        var last: Point
        var lowest: Point
        var highest: Point

        init(_ point: Point) {
            first = point
            last = point
            lowest = point
            highest = point
        }

        mutating func add(_ point: Point) {
            last = point
            if point.value < lowest.value { lowest = point }
            if point.value > highest.value { highest = point }
        }

        var points: [Point] {
            var ids = Set<Int>()
            return [first, lowest, highest, last]
                .filter { ids.insert($0.id).inserted }
                .sorted { $0.id < $1.id }
        }
    }
}

private struct RecordedRideTrendView: View {
    @Environment(\.appAppearance) private var appearance
    let ride: RideRecording
    let metrics: [RecordedRideMetric]
    @State private var metric: RecordedRideMetric
    @State private var plot: RecordedRidePlot?
    @State private var selectedSeconds: Double?

    init(ride: RideRecording, metrics: [RecordedRideMetric]) {
        self.ride = ride
        self.metrics = metrics
        _metric = State(initialValue: metrics.first ?? .watts)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ride trends")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Picker("Metric", selection: $metric) {
                ForEach(metrics, id: \.self) { item in
                    Text(item.optionLabel).tag(item)
                }
            }
            if let plot, plot.metric == metric {
                if plot.points.isEmpty {
                    Text("No readings for this metric.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                } else {
                    trend(plot)
                }
            } else {
                ProgressView("Preparing chart…")
                    .frame(maxWidth: .infinity, minHeight: 160)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .task(id: metric) { await updatePlot() }
    }

    @MainActor
    private func updatePlot() async {
        selectedSeconds = nil
        let sampleData = ride.samples
        let startedAt = ride.summary.startedAt
        let selectedMetric = metric
        let job = Task.detached(priority: .userInitiated) {
            RecordedRidePlot.make(metric: selectedMetric, samples: sampleData, startedAt: startedAt)
        }
        let result = await withTaskCancellationHandler {
            await job.value
        } onCancel: {
            job.cancel()
        }
        if !Task.isCancelled { plot = result }
    }

    private func trend(_ plot: RecordedRidePlot) -> some View {
        let selected = selectedPoint(in: plot.points)
        return VStack(alignment: .leading, spacing: 10) {
            chart(plot, selected: selected)
            if let reading = selected ?? plot.points.last {
                HStack {
                    Text("\(selected == nil ? "Last reading" : "Selected") · \(RecordedRideFormatting.elapsed(reading.elapsed))")
                        .foregroundStyle(Theme.dim)
                    Spacer(minLength: 8)
                    Text(RecordedRideFormatting.number(reading.value, unit: metric.unit))
                        .monospacedDigit()
                }
                .font(.footnote)
                .accessibilityElement(children: .combine)
            }
            if let selected {
                NavigationLink {
                    RecordedRideSampleView(sample: ride.samples[selected.id], startedAt: ride.summary.startedAt)
                } label: {
                    Label("Open selected reading", systemImage: "info.circle")
                }
                .glassButton()
            }
        }
    }

    private func chart(_ plot: RecordedRidePlot, selected: RecordedRidePlot.Point?) -> some View {
        Chart {
            ForEach(plot.points) { point in
                LineMark(
                    x: .value("Elapsed time", point.elapsed),
                    y: .value(metric.title, point.value),
                    series: .value("Segment", point.segment)
                )
                .foregroundStyle(appearance.accent.color)
                if plot.points.count <= 40 {
                    PointMark(x: .value("Elapsed time", point.elapsed), y: .value(metric.title, point.value))
                        .symbolSize(12)
                        .foregroundStyle(appearance.accent.color)
                }
            }
            if let selected {
                RuleMark(x: .value("Selected time", selected.elapsed))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .foregroundStyle(Theme.dim)
                    .accessibilityHidden(true)
                PointMark(x: .value("Selected time", selected.elapsed), y: .value(metric.title, selected.value))
                    .symbolSize(42)
                    .foregroundStyle(appearance.accent.color)
                    .accessibilityHidden(true)
            }
        }
        .chartXScale(domain: 0...max(1, plot.duration))
        .chartXSelection(value: $selectedSeconds)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { tick in
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel {
                    if let seconds = tick.as(Double.self) {
                        Text(RecordedRideFormatting.elapsed(seconds))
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
        .frame(height: 190)
        .accessibilityLabel(metric.optionLabel)
    }

    private func selectedPoint(in points: [RecordedRidePlot.Point]) -> RecordedRidePlot.Point? {
        guard let selectedSeconds else { return nil }
        return points.min { abs($0.elapsed - selectedSeconds) < abs($1.elapsed - selectedSeconds) }
    }
}

private struct RecordedRideSamplesView: View {
    let ride: RideRecording
    @State private var page = 0
    private let pageSize = 64

    private var pageCount: Int { max(1, (ride.samples.count + pageSize - 1) / pageSize) }
    private var firstIndex: Int { page * pageSize }
    private var endIndex: Int { min(firstIndex + pageSize, ride.samples.count) }

    var body: some View {
        List {
            Section {
                ForEach(firstIndex..<endIndex, id: \.self) { index in
                    let sample = ride.samples[index]
                    NavigationLink {
                        RecordedRideSampleView(sample: sample, startedAt: ride.summary.startedAt)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(RecordedRideFormatting.propertyTitle(sample))
                                .font(.subheadline.weight(.semibold))
                            Text("\(RecordedRideFormatting.elapsed(sample.recordedAt.timeIntervalSince(ride.summary.startedAt))) · \(RecordedRideFormatting.reading(sample))")
                                .font(.footnote)
                                .foregroundStyle(Theme.dim)
                                .lineLimit(1)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            } header: {
                Text("Readings \((firstIndex + 1).formatted())–\(endIndex.formatted()) of \(ride.samples.count.formatted())")
            }
        }
        .id(page)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) {
            if pageCount > 1 { pagingControls }
        }
        .background(Theme.background)
        .navigationTitle("All readings")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var pagingControls: some View {
        VStack(spacing: 8) {
            HStack {
                Button {
                    page -= 1
                } label: {
                    Label("Previous page", systemImage: "chevron.left")
                        .labelStyle(.iconOnly)
                }
                .disabled(page == 0)
                .glassButton()

                Spacer(minLength: 8)
                Text("Page \((page + 1).formatted()) of \(pageCount.formatted())")
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                Spacer(minLength: 8)

                Button {
                    page += 1
                } label: {
                    Label("Next page", systemImage: "chevron.right")
                        .labelStyle(.iconOnly)
                }
                .disabled(page == pageCount - 1)
                .glassButton()
            }
            if pageCount > 3 {
                Slider(value: Binding(get: { Double(page) }, set: { page = Int($0) }),
                       in: 0...Double(pageCount - 1), step: 1) {
                    Text("Jump to page")
                }
                .accessibilityValue("Page \((page + 1).formatted())")
            }
        }
        .frame(maxWidth: 680)
        .card(12)
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
    }
}

private struct RecordedRideSampleView: View {
    let sample: RideTelemetrySample
    let startedAt: Date

    var body: some View {
        Form {
            Section("Reading") {
                LabeledContent("Property", value: RecordedRideFormatting.propertyTitle(sample))
                LabeledContent("Property ID", value: sample.propertyKey)
                LabeledContent("Time in ride", value: RecordedRideFormatting.elapsed(
                    sample.recordedAt.timeIntervalSince(startedAt), includeMilliseconds: true
                ))
                LabeledContent("Recorded at") {
                    Text(sample.recordedAt, format: .dateTime.day().month(.abbreviated).hour().minute().second())
                }
                if sample.unit != nil, let number = sample.normalizedNumber {
                    LabeledContent("Measurement", value: RecordedRideFormatting.number(number, unit: sample.unit))
                }
            }
            Section("Value from scooter") {
                LabeledContent("Type code", value: sample.typeCode.formatted())
                Text(RecordedRideFormatting.rawValue(sample))
                    .textSelection(.enabled)
            }
            if let derived = sample.derived {
                Section("Calculated readings") {
                    if let power = derived.batteryWatts {
                        LabeledContent("Battery power", value: RecordedRideFormatting.number(power, unit: "W"))
                        if let directionKnown = derived.powerDirectionKnown {
                            LabeledContent("Power direction", value: directionKnown ? "Known" : "Unavailable")
                        }
                    }
                    if let speed = derived.averageSpeedKph {
                        LabeledContent("Average speed", value: RecordedRideFormatting.number(speed, unit: "km/h"))
                    }
                    if let heatLoss = derived.estimatedHeatLossWatts {
                        LabeledContent("Estimated heat loss", value: RecordedRideFormatting.number(heatLoss, unit: "W"))
                    }
                    if let heatRise = derived.estimatedTemperatureRiseCelsius {
                        LabeledContent("Estimated temperature rise", value: RecordedRideFormatting.number(heatRise, unit: "°C"))
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Reading details")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private enum RecordedRideFormatting {
    static func propertyTitle(_ sample: RideTelemetrySample) -> String {
        Catalog.labels[sample.propertyKey] ?? sample.propertyName ?? "Property \(sample.propertyKey)"
    }

    static func reading(_ sample: RideTelemetrySample) -> String {
        if sample.unit != nil, let number = sample.normalizedNumber {
            return self.number(number, unit: sample.unit)
        }
        return rawValue(sample)
    }

    static func rawValue(_ sample: RideTelemetrySample) -> String {
        guard !Catalog.sensitive.contains(sample.propertyKey) else { return "Hidden" }
        switch sample.value {
        case .boolean(let value): return value ? "On" : "Off"
        case .integer(let value): return value.formatted()
        case .unsigned(let value): return value.formatted()
        case .decimal(let value): return String(value)
        case .text(let value): return value
        }
    }

    static func number(_ number: Double, unit: String?) -> String {
        let value = Fmt.num(number, decimals: 3)
        if let unit, value != "—" { return "\(value) \(unit)" }
        return value
    }

    static func duration(_ summary: RideArchiveSummary) -> String {
        guard let end = summary.endedAt else { return "End time unavailable" }
        return elapsed(end.timeIntervalSince(summary.startedAt))
    }

    static func elapsed(_ interval: TimeInterval, includeMilliseconds: Bool = false) -> String {
        guard interval.isFinite, interval < Double(Int32.max) else { return "—" }
        let duration = max(0, interval)
        let seconds = Int(duration)
        let time: String
        if seconds >= 3_600 {
            time = String(format: "%d:%02d:%02d", seconds / 3_600, (seconds / 60) % 60, seconds % 60)
        } else {
            time = String(format: "%d:%02d", seconds / 60, seconds % 60)
        }
        guard includeMilliseconds else { return time }
        let milliseconds = Int((duration - Double(seconds)) * 1_000)
        return time + String(format: ".%03d", milliseconds)
    }
}
