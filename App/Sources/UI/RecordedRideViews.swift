import Charts
import Solta5Core
import SwiftUI
import UIKit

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
    @State private var deletionCandidate: RideArchiveSummary?
    @State private var pendingDeletion: UUID?
    @State private var deletionError: String?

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
                    .contextMenu {
                        Button("Delete recording", systemImage: "trash", role: .destructive) {
                            deletionCandidate = summary
                        }
                        .disabled(pendingDeletion != nil)
                    }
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
        .confirmationDialog("Delete recorded ride?", isPresented: Binding(
            get: { deletionCandidate != nil },
            set: { if !$0 { deletionCandidate = nil } }
        ), titleVisibility: .visible, presenting: deletionCandidate) { summary in
            Button("Delete recording", role: .destructive) { pendingDeletion = summary.id }
            Button("Cancel", role: .cancel) { }
        } message: { _ in
            Text("The saved readings for this ride will be removed from this iPhone.")
        }
        .alert("Couldn’t delete recording", isPresented: Binding(
            get: { deletionError != nil }, set: { if !$0 { deletionError = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(deletionError ?? "")
        }
        .task(id: pendingDeletion) {
            guard let id = pendingDeletion else { return }
            do {
                try await archive.deleteRide(id: id)
            } catch {
                if !Task.isCancelled { deletionError = error.localizedDescription }
            }
            pendingDeletion = nil
        }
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
        case loaded(RideRecording, RecordedRideOverview)
        case failed
    }

    private enum Action: Equatable {
        case export
        case delete

        var progressText: String {
            switch self {
            case .export: return "Preparing export…"
            case .delete: return "Deleting recording…"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    let archive: RideArchiveController
    let summary: RideArchiveSummary
    @State private var content: Content = .loading
    @State private var loadAttempt = 0
    @State private var action: Action?
    @State private var actionError: String?
    @State private var confirmDeletion = false
    @State private var shareItem: RecordedRideShareItem?
    @State private var pendingExportCleanup: URL?

    var body: some View {
        Group {
            switch content {
            case .loading:
                ProgressView("Opening recording…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded(let ride, let overview):
                rideDetails(ride, overview: overview)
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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Export ride", systemImage: "square.and.arrow.up") { action = .export }
                    Button("Delete recording", systemImage: "trash", role: .destructive) { confirmDeletion = true }
                } label: {
                    Label("Ride actions", systemImage: "ellipsis.circle")
                }
                .disabled(action != nil)
            }
        }
        .safeAreaInset(edge: .top) {
            if let action {
                ProgressView(action.progressText)
                    .card(12)
                    .padding(.horizontal, 16)
            }
        }
        .confirmationDialog("Delete recorded ride?", isPresented: $confirmDeletion, titleVisibility: .visible) {
            Button("Delete recording", role: .destructive) { action = .delete }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("The saved readings for this ride will be removed from this iPhone.")
        }
        .alert("Ride action failed", isPresented: Binding(
            get: { actionError != nil }, set: { if !$0 { actionError = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(actionError ?? "")
        }
        .sheet(item: $shareItem, onDismiss: clearExport) { item in
            RecordedRideShareSheet(url: item.url) { shareItem = nil }
        }
        .task(id: loadAttempt) { await load() }
        .task(id: action) {
            if let action { await perform(action) }
        }
    }

    private func rideDetails(_ ride: RideRecording, overview: RecordedRideOverview) -> some View {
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
                    RecordedRideSummaryCard(overview: overview)
                    if !overview.metrics.isEmpty {
                        RecordedRideTrendView(ride: ride, metrics: overview.metrics)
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
            let summary = ride.summary
            let job = Task.detached(priority: .userInitiated) {
                RecordedRideOverview.make(summary: summary, samples: samples)
            }
            let overview = await withTaskCancellationHandler {
                await job.value
            } onCancel: {
                job.cancel()
            }
            guard !Task.isCancelled else { return }
            content = .loaded(ride, overview)
        } catch {
            if !Task.isCancelled { content = .failed }
        }
    }

    @MainActor
    private func perform(_ action: Action) async {
        defer { self.action = nil }
        do {
            switch action {
            case .export:
                let url = try await archive.exportRide(id: summary.id)
                guard !Task.isCancelled else {
                    RideArchiveController.removeExport(url)
                    return
                }
                pendingExportCleanup = url
                shareItem = RecordedRideShareItem(url: url)
            case .delete:
                try await archive.deleteRide(id: summary.id)
                if !Task.isCancelled { dismiss() }
            }
        } catch {
            if !Task.isCancelled { actionError = error.localizedDescription }
        }
    }

    private func clearExport() {
        if let url = pendingExportCleanup { RideArchiveController.removeExport(url) }
        pendingExportCleanup = nil
    }
}

private struct RecordedRideShareItem: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct RecordedRideShareSheet: UIViewControllerRepresentable {
    let url: URL
    let onComplete: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            Task { @MainActor in onComplete() }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) { }
}

private struct RecordedRideOverview: Sendable {
    let metrics: [RecordedRideMetric]
    let duration: TimeInterval
    let telemetrySeconds: TimeInterval
    let peakSpeed: Double?
    let meanSpeed: Double?
    let odometerDistance: Double?
    let initialCharge: Double?
    let finalCharge: Double?
    let peakBatteryTemperature: Double?
    let peakMotorRise: Double?
    let signedEnergy: Energy
    let magnitudeEnergy: Energy

    private static let maximumGap: TimeInterval = 3

    struct Energy: Sendable {
        private var previous: (seconds: TimeInterval, watts: Double)?
        private(set) var suppliedWattSeconds: Double = 0
        private(set) var returnedWattSeconds: Double = 0
        private(set) var coveredSeconds: TimeInterval = 0

        var suppliedWh: Double { suppliedWattSeconds / 3_600 }
        var returnedWh: Double { returnedWattSeconds / 3_600 }

        mutating func record(watts: Double?, at seconds: TimeInterval) {
            guard let watts, watts.isFinite else { previous = nil; return }
            defer { previous = (seconds, watts) }
            guard let previous else { return }
            let span = seconds - previous.seconds
            guard span > 0, span <= RecordedRideOverview.maximumGap else { return }
            coveredSeconds += span
            if (previous.watts < 0 && watts > 0) || (previous.watts > 0 && watts < 0) {
                // Split the trapezoid at the zero crossing so returning and supplying stay distinct.
                let firstSpan = span * abs(previous.watts) / (abs(previous.watts) + abs(watts))
                add(wattSeconds: previous.watts * firstSpan / 2)
                add(wattSeconds: watts * (span - firstSpan) / 2)
            } else {
                add(wattSeconds: (previous.watts + watts) * span / 2)
            }
        }

        private mutating func add(wattSeconds: Double) {
            if wattSeconds >= 0 { suppliedWattSeconds += wattSeconds }
            else { returnedWattSeconds -= wattSeconds }
        }
    }

    static func make(summary: RideArchiveSummary, samples: [RideTelemetrySample]) -> Self {
        var lastSampleTime: TimeInterval?
        var lastSpeed: (seconds: TimeInterval, value: Double)?
        var speedIntegral = 0.0
        var speedSeconds = 0.0
        var telemetrySeconds = 0.0
        var peakSpeed: Double?
        var initialCharge: Double?
        var finalCharge: Double?
        var firstOdometer: Double?
        var lastOdometer: Double?
        var odometerReset = false
        var peakBatteryTemperature: Double?
        var peakMotorRise: Double?
        var signedEnergy = Energy()
        var magnitudeEnergy = Energy()

        for (index, sample) in samples.enumerated() {
            if index.isMultiple(of: 1_024), Task.isCancelled { break }
            let seconds = sample.recordedAt.timeIntervalSince(summary.startedAt)
            guard seconds.isFinite, seconds >= 0 else { continue }
            if let lastSampleTime {
                let span = seconds - lastSampleTime
                if span > 0, span <= maximumGap { telemetrySeconds += span }
            }
            lastSampleTime = seconds

            let property = sample.propertyKey
            let value = sample.normalizedNumber
            let derived = sample.derived
            let speedReading = derived?.averageSpeedKph ?? (property == "2.1" ? value : nil)
            if let speed = speedReading, speed.isFinite, speed >= 0 {
                peakSpeed = max(peakSpeed ?? speed, speed)
                if let lastSpeed {
                    let span = seconds - lastSpeed.seconds
                    if span > 0, span <= maximumGap {
                        speedIntegral += (lastSpeed.value + speed) * span / 2
                        speedSeconds += span
                    }
                }
                lastSpeed = (seconds, speed)
            } else if derived != nil {
                lastSpeed = nil
            }

            if property == "1.2", let value, (0...100).contains(value) {
                initialCharge = initialCharge ?? value
                finalCharge = value
            }
            if property == "2.6", sample.unit == "km", let value, value.isFinite, value >= 0 {
                if let previous = lastOdometer ?? firstOdometer {
                    if value < previous { odometerReset = true }
                    lastOdometer = value
                } else {
                    firstOdometer = value
                }
            }
            if property == "3.2", let value, value.isFinite {
                peakBatteryTemperature = max(peakBatteryTemperature ?? value, value)
            }
            if let rise = derived?.estimatedTemperatureRiseCelsius, rise.isFinite {
                peakMotorRise = max(peakMotorRise ?? rise, rise)
            }

            if let derived {
                signedEnergy.record(watts: derived.powerDirectionKnown == true ? derived.batteryWatts : nil, at: seconds)
                let magnitude = derived.batteryWatts?.magnitude ?? (property == "1.6" ? value : nil)
                magnitudeEnergy.record(watts: magnitude, at: seconds)
            } else if property == "1.6" {
                signedEnergy.record(watts: nil, at: seconds)
                magnitudeEnergy.record(watts: value?.magnitude, at: seconds)
            }
        }

        let duration = summary.endedAt?.timeIntervalSince(summary.startedAt) ?? lastSampleTime ?? 0
        let distance: Double?
        if !odometerReset, let firstOdometer, let lastOdometer {
            distance = lastOdometer - firstOdometer
        } else {
            distance = nil
        }
        return Self(metrics: RecordedRideMetric.available(in: samples), duration: duration,
                    telemetrySeconds: telemetrySeconds, peakSpeed: peakSpeed,
                    meanSpeed: speedSeconds > 0 ? speedIntegral / speedSeconds : nil,
                    odometerDistance: distance,
                    initialCharge: initialCharge, finalCharge: finalCharge,
                    peakBatteryTemperature: peakBatteryTemperature, peakMotorRise: peakMotorRise,
                    signedEnergy: signedEnergy, magnitudeEnergy: magnitudeEnergy)
    }

    func coverage(of seconds: TimeInterval) -> String? {
        guard duration.isFinite, duration > 0, seconds > 0 else { return nil }
        return min(1, seconds / duration).formatted(.percent.precision(.fractionLength(0)))
    }
}

private struct RecordedRideSummaryCard: View {
    let overview: RecordedRideOverview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ride summary")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 12)], alignment: .leading, spacing: 12) {
                if let mean = overview.meanSpeed { tile("Mean speed readings", mean, unit: "km/h") }
                if let peak = overview.peakSpeed { tile("Peak speed reading", peak, unit: "km/h") }
                if let distance = overview.odometerDistance { tile("Observed distance", distance, unit: "km") }
                if let start = overview.initialCharge, let end = overview.finalCharge {
                    MetricTile(title: "Battery first → last", value: "\(Fmt.percent(start)) → \(Fmt.percent(end))")
                }
                if let temperature = overview.peakBatteryTemperature { tile("Peak battery temp.", temperature, unit: "°C") }
                if let rise = overview.peakMotorRise { tile("Peak estimated temp. rise", rise, unit: "°C") }
                if overview.signedEnergy.coveredSeconds > 0 {
                    tile("Energy supplied", overview.signedEnergy.suppliedWh, unit: "Wh")
                    tile("Energy returned", overview.signedEnergy.returnedWh, unit: "Wh")
                } else if overview.magnitudeEnergy.coveredSeconds > 0 {
                    tile("Energy magnitude", overview.magnitudeEnergy.suppliedWh, unit: "Wh")
                }
                if let coverage = overview.coverage(of: overview.telemetrySeconds) {
                    MetricTile(title: "Telemetry coverage", value: coverage)
                }
            }
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var caption: String? {
        if let signed = overview.coverage(of: overview.signedEnergy.coveredSeconds) {
            return "Estimated energy covers \(signed) of the recording with known power direction. Gaps over 3 s are excluded."
        }
        if let magnitude = overview.coverage(of: overview.magnitudeEnergy.coveredSeconds) {
            return "Estimated energy magnitude covers \(magnitude) of the recording. Power direction was unavailable for this estimate."
        }
        return nil
    }

    private func tile(_ title: String, _ value: Double, unit: String) -> some View {
        MetricTile(title: title, value: Fmt.num(value, decimals: 2), unit: unit)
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
    let timeline: [Int]
    let duration: TimeInterval
    let low: Double
    let high: Double
    let isolatedPoints: Set<Int>

    private init(metric: RecordedRideMetric, points: [Point], timeline: [Int], duration: TimeInterval) {
        self.metric = metric
        self.points = points
        self.timeline = timeline
        self.duration = duration
        low = points.map(\.value).min() ?? 0
        high = points.map(\.value).max() ?? 0
        var counts: [Int: Int] = [:]
        for point in points { counts[point.segment, default: 0] += 1 }
        isolatedPoints = Set(points.lazy.filter { counts[$0.segment] == 1 }.map(\.id))
    }

    /// Keep up to four readings per bucket, including extrema, for long rides.
    /// The full telemetry remains available through the reading browser.
    static func make(metric: RecordedRideMetric, samples: [RideTelemetrySample], startedAt: Date,
                     bucketLimit: Int) -> Self {
        let bucketSize = max(1, (samples.count + bucketLimit - 1) / bucketLimit)
        var points: [Point] = []
        var timeline: [Int] = []
        var needsTimelineSort = false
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
            if let last = timeline.last, sample.recordedAt < samples[last].recordedAt { needsTimelineSort = true }
            timeline.append(index)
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
        if needsTimelineSort, !Task.isCancelled {
            timeline.sort { samples[$0].recordedAt < samples[$1].recordedAt }
        }
        return Self(metric: metric, points: points, timeline: timeline, duration: duration)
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
    @State private var overlays: [RecordedRideMetric] = []
    @State private var plots: [RecordedRidePlot] = []
    @State private var selectedSeconds: Double?

    init(ride: RideRecording, metrics: [RecordedRideMetric]) {
        self.ride = ride
        self.metrics = metrics
        _metric = State(initialValue: metrics.first ?? .watts)
    }

    private var selectedMetrics: [RecordedRideMetric] { [metric] + overlays.filter { $0 != metric } }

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
            if metrics.count > 1 {
                Menu {
                    ForEach(metrics.filter { $0 != metric }, id: \.self) { item in
                        Button {
                            toggleOverlay(item)
                        } label: {
                            Label(item.optionLabel, systemImage: overlays.contains(item) ? "checkmark.circle.fill" : "circle")
                        }
                        .disabled(!overlays.contains(item) && selectedMetrics.count >= 3)
                    }
                } label: {
                    Label("Compare metrics", systemImage: "chart.xyaxis.line")
                }
                .glassButton()
            }
            if plots.map(\.metric) == selectedMetrics {
                if plots.contains(where: { !$0.points.isEmpty }) {
                    trend(plots)
                } else {
                    Text("No readings for these metrics.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                }
            } else {
                ProgressView("Preparing chart…")
                    .frame(maxWidth: .infinity, minHeight: 160)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .onChange(of: metric) { _, selected in overlays.removeAll { $0 == selected } }
        .task(id: selectedMetrics) { await updatePlots() }
    }

    @MainActor
    private func updatePlots() async {
        selectedSeconds = nil
        let sampleData = ride.samples
        let startedAt = ride.summary.startedAt
        let selected = selectedMetrics
        let job = Task.detached(priority: .userInitiated) {
            selected.map {
                RecordedRidePlot.make(metric: $0, samples: sampleData, startedAt: startedAt,
                                      bucketLimit: 120 / selected.count)
            }
        }
        let result = await withTaskCancellationHandler {
            await job.value
        } onCancel: {
            job.cancel()
        }
        if !Task.isCancelled { plots = result }
    }

    private func toggleOverlay(_ item: RecordedRideMetric) {
        if let index = overlays.firstIndex(of: item) { overlays.remove(at: index) }
        else if selectedMetrics.count < 3 { overlays.append(item) }
    }

    private func trend(_ plots: [RecordedRidePlot]) -> some View {
        let comparison = plots.count > 1
        return VStack(alignment: .leading, spacing: 10) {
            chart(plots, comparison: comparison)
            if comparison {
                Text("Each line uses 0–100% of its own range. Reading values below use the original units.")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
            }
            if let selectedSeconds {
                Text("Nearest readings · \(RecordedRideFormatting.elapsed(selectedSeconds))")
                    .font(.footnote.weight(.semibold))
            }
            ForEach(plots.indices, id: \.self) { index in
                legendRow(plots[index], index: index, comparison: comparison)
            }
            if let first = plots.first, let selectedIndex = selectedIndex(in: first) {
                NavigationLink {
                    RecordedRideSampleView(sample: ride.samples[selectedIndex], startedAt: ride.summary.startedAt)
                } label: {
                    Label("Open selected reading", systemImage: "info.circle")
                }
                .glassButton()
            }
        }
    }

    private func legendRow(_ plot: RecordedRidePlot, index: Int, comparison: Bool) -> some View {
        let readingIndex = selectedSeconds == nil ? plot.timeline.last : selectedIndex(in: plot)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: legendSymbol(index))
                .foregroundStyle(lineColor(index))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(plot.metric.title).fontWeight(.semibold)
                if comparison {
                    Text("\(Fmt.num(plot.low))–\(RecordedRideFormatting.number(plot.high, unit: plot.metric.unit))")
                        .foregroundStyle(Theme.dim)
                }
            }
            Spacer(minLength: 4)
            if let readingIndex, let value = plot.metric.value(in: ride.samples[readingIndex]) {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(RecordedRideFormatting.number(value, unit: plot.metric.unit))
                        .monospacedDigit()
                    Text(RecordedRideFormatting.elapsed(elapsed(for: readingIndex)))
                        .foregroundStyle(Theme.dim)
                }
            } else {
                Text("No nearby reading").foregroundStyle(Theme.dim)
            }
        }
        .font(.footnote)
        .accessibilityElement(children: .combine)
    }

    private func chart(_ plots: [RecordedRidePlot], comparison: Bool) -> some View {
        let duration = plots.map(\.duration).max() ?? 0
        let axis: ClosedRange<Double> = comparison ? 0...100 : axisRange(for: plots.first)
        return Chart {
            ForEach(plots.indices, id: \.self) { index in
                marks(for: plots[index], index: index, comparison: comparison)
            }
            if let selectedSeconds {
                RuleMark(x: .value("Selected time", selectedSeconds))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .foregroundStyle(Theme.dim)
                    .accessibilityHidden(true)
            }
        }
        .chartXScale(domain: 0...max(1, duration))
        .chartYScale(domain: axis)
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
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { tick in
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel {
                    if let value = tick.as(Double.self) {
                        Text(comparison ? "\(Fmt.whole(value))%" : Fmt.num(value))
                    }
                }
            }
        }
        .frame(height: 190)
        .accessibilityLabel(comparison ? "Comparison of \(plots.map { $0.metric.title }.joined(separator: ", "))" : metric.optionLabel)
    }

    @ChartContentBuilder
    private func marks(for plot: RecordedRidePlot, index: Int, comparison: Bool) -> some ChartContent {
        let low = plot.low
        let high = plot.high
        let color = lineColor(index)
        let isolated = plot.isolatedPoints
        ForEach(plot.points) { point in
            let value = chartValue(point.value, low: low, high: high, comparison: comparison)
            LineMark(
                x: .value("Elapsed time", point.elapsed),
                y: .value(plot.metric.title, value),
                series: .value("Series", "\(index).\(point.segment)")
            )
            .lineStyle(StrokeStyle(lineWidth: 2, dash: lineDash(index)))
            .foregroundStyle(color)
            if plot.points.count <= 40 || isolated.contains(point.id) {
                PointMark(x: .value("Elapsed time", point.elapsed), y: .value(plot.metric.title, value))
                    .symbolSize(12)
                    .foregroundStyle(color)
            }
        }
        if let index = selectedIndex(in: plot), let value = plot.metric.value(in: ride.samples[index]) {
            PointMark(x: .value("Selected time", elapsed(for: index)),
                      y: .value(plot.metric.title, chartValue(value, low: low, high: high, comparison: comparison)))
                .symbolSize(42)
                .foregroundStyle(color)
                .accessibilityHidden(true)
        }
    }

    private func chartValue(_ value: Double, low: Double, high: Double, comparison: Bool) -> Double {
        guard comparison else { return value }
        return high > low ? (value - low) / (high - low) * 100 : 50
    }

    private func axisRange(for plot: RecordedRidePlot?) -> ClosedRange<Double> {
        guard let plot else { return 0...1 }
        let span = plot.high - plot.low
        if span > 0 { return (plot.low - span * 0.06)...(plot.high + span * 0.06) }
        let pad = max(abs(plot.low) * 0.05, 0.1)
        return (plot.low - pad)...(plot.high + pad)
    }

    private func selectedIndex(in plot: RecordedRidePlot) -> Int? {
        guard let selectedSeconds, !plot.timeline.isEmpty else { return nil }
        // The drawing keeps only a few points per bucket. The cursor searches original readings.
        var lower = 0
        var upper = plot.timeline.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if elapsed(for: plot.timeline[middle]) < selectedSeconds { lower = middle + 1 }
            else { upper = middle }
        }
        let candidates = [max(0, lower - 1), min(lower, plot.timeline.count - 1)]
        let closest = candidates.map { plot.timeline[$0] }.min {
            abs(elapsed(for: $0) - selectedSeconds) < abs(elapsed(for: $1) - selectedSeconds)
        }
        guard let closest, abs(elapsed(for: closest) - selectedSeconds) <= 3 else { return nil }
        return closest
    }

    private func elapsed(for index: Int) -> TimeInterval {
        max(0, ride.samples[index].recordedAt.timeIntervalSince(ride.summary.startedAt))
    }

    private func lineColor(_ index: Int) -> Color {
        switch index {
        case 0: return appearance.accent.color
        case 1: return .orange
        default: return .purple
        }
    }

    private func lineDash(_ index: Int) -> [CGFloat] {
        switch index {
        case 0: return []
        case 1: return [6, 4]
        default: return [2, 4]
        }
    }

    private func legendSymbol(_ index: Int) -> String {
        index == 0 ? "minus" : "ellipsis"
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
