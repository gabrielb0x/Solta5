import Charts
import Solta5Core
import SwiftUI
import UIKit

struct RideCaptureCard: View {
    @ObservedObject var archive: RideArchiveController
    @Environment(\.appAppearance) private var appearance
    let automatic: Bool
    let connected: Bool
    let start: () -> Void
    let finish: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            recordingControls
            if let error = archive.errorMessage {
                Label(L10n.text(error), systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Theme.warn)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    @ViewBuilder
    private var recordingControls: some View {
        switch archive.recordingState {
        case .idle:
            if automatic {
                status("Automatic ride capture", icon: "waveform.path", color: appearance.accent.color)
                Text(connected
                     ? "Your next ride starts capturing when you move."
                     : "Connect your scooter to capture your next ride.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.dim)
            } else {
                status("Manual ride capture", icon: "waveform.path", color: appearance.accent.color)
                if connected {
                    Button("Start recording", systemImage: "record.circle", action: start)
                        .glassButton(prominent: true)
                } else {
                    Text("Connect your scooter to start recording.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.dim)
                }
            }
        case .starting:
            ProgressView("Starting recording…")
        case .recording:
            status("Capturing ride", icon: "record.circle.fill", color: Theme.bad)
            Text("You can keep this ride after reviewing its readings.")
                .font(.subheadline)
                .foregroundStyle(Theme.dim)
            finishButton
        case .paused:
            status("Capture paused", icon: "pause.circle", color: Theme.warn)
            Text("Reconnect to continue or review the readings captured so far.")
                .font(.subheadline)
                .foregroundStyle(Theme.dim)
            finishButton
        case .saving:
            ProgressView("Preparing ride for review…")
        }
    }

    private func status(_ title: LocalizedStringKey, icon: String, color: Color) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }

    private var finishButton: some View {
        Button("Finish and review", systemImage: "stop.circle", action: finish)
            .glassButton()
    }
}

struct RideLibraryLinks: View {
    @ObservedObject var archive: RideArchiveController

    var body: some View {
        NavigationLink(value: TripsDestination.library(.recent)) {
            TripsMenuLabel("Recent rides", subtitle: "Choose which rides to keep.", icon: "tray",
                           count: archive.drafts.count)
        }
        .buttonStyle(.plain)

        NavigationLink(value: TripsDestination.library(.saved)) {
            TripsMenuLabel("Saved rides", subtitle: "View charts and export your rides.", icon: "archivebox",
                           count: archive.recordings.count)
        }
        .buttonStyle(.plain)
    }
}

enum RideLibrary: Hashable {
    case recent, saved

    var isDraft: Bool { self == .recent }
    var title: LocalizedStringKey { isDraft ? "Recent rides" : "Saved rides" }
    var deleteTitle: LocalizedStringKey { isDraft ? "Discard ride" : "Delete recording" }
    var confirmationTitle: LocalizedStringKey { isDraft ? "Discard this ride?" : "Delete recorded ride?" }
    var confirmationMessage: LocalizedStringKey {
        isDraft
            ? "The captured readings for this ride will be removed from this iPhone."
            : "The saved readings for this ride will be removed from this iPhone."
    }
}

struct RideArchiveLibraryView: View {
    private enum Action: Equatable {
        case save(UUID)
        case delete(UUID)
    }

    @ObservedObject var archive: RideArchiveController
    let library: RideLibrary
    @State private var deletionCandidate: RideArchiveSummary?
    @State private var action: Action?
    @State private var actionError: String?

    private var rides: [RideArchiveSummary] { library.isDraft ? archive.drafts : archive.recordings }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if library.isDraft {
                    Text("The last 12 rides stay here for up to 7 days. Save a ride to keep its readings.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 4)
                    if archive.recordingState == .saving {
                        ProgressView("Preparing ride for review…")
                            .frame(maxWidth: .infinity)
                            .card(14)
                    }
                }
                ForEach(rides) { summary in
                    NavigationLink(value: TripsDestination.recordedRide(summary.id, library)) {
                        RecordedRideRow(summary: summary)
                            .card(14)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        if library.isDraft {
                            Button("Save ride", systemImage: "archivebox") { action = .save(summary.id) }
                                .disabled(action != nil)
                        }
                        Button(library.deleteTitle, systemImage: "trash", role: .destructive) {
                            deletionCandidate = summary
                        }
                        .disabled(action != nil)
                    }
                }
                if rides.isEmpty, !library.isDraft || archive.recordingState != .saving {
                    ContentUnavailableView(
                        library.isDraft ? "No rides to review" : "No saved rides",
                        systemImage: library.isDraft ? "tray" : "archivebox",
                        description: Text(library.isDraft
                                          ? "Finished rides appear here."
                                          : "Save a recent ride to keep it here.")
                    )
                }
            }
            .frame(maxWidth: 680)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(library.title)
        .navigationBarTitleDisplayMode(.inline)
        .background(Theme.background)
        .confirmationDialog(library.confirmationTitle, isPresented: Binding(
            get: { deletionCandidate != nil },
            set: { if !$0 { deletionCandidate = nil } }
        ), titleVisibility: .visible, presenting: deletionCandidate) { summary in
            Button(library.deleteTitle, role: .destructive) { action = .delete(summary.id) }
            Button("Cancel", role: .cancel) { }
        } message: { _ in
            Text(library.confirmationMessage)
        }
        .alert("Ride action failed", isPresented: Binding(
            get: { actionError != nil }, set: { if !$0 { actionError = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(L10n.text(actionError ?? ""))
        }
        .task(id: action) {
            guard let action else { return }
            defer { self.action = nil }
            do {
                switch action {
                case .save(let id): try await archive.saveDraft(id: id)
                case .delete(let id): try await archive.deleteRide(id: id, isDraft: library.isDraft)
                }
            } catch {
                if !Task.isCancelled { actionError = error.localizedDescription }
            }
        }
    }
}

private struct RecordedRideRow: View {
    @Environment(\.appAppearance) private var appearance
    let summary: RideArchiveSummary

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform.path")
                .foregroundStyle(appearance.accent.color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(summary.startedAt, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                    .font(.headline)
                Text(L10n.format("%@ readings · %@", summary.sampleCount.formatted(), RecordedRideFormatting.duration(summary)))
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
                .foregroundStyle(appearance.accent.color)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

struct RecordedRideDetailView: View {
    private enum Content {
        case loading
        case loaded(RideRecording, RecordedRideOverview)
        case failed
    }

    private enum Action: Equatable {
        case save
        case export
        case delete

        var progressText: String {
            switch self {
            case .save: return "Saving ride…"
            case .export: return "Preparing export…"
            case .delete: return "Deleting recording…"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @ObservedObject var archive: RideArchiveController
    let id: UUID
    let library: RideLibrary
    @State private var content: Content = .loading
    @State private var loadAttempt = 0
    @State private var action: Action?
    @State private var actionError: String?
    @State private var confirmDeletion = false
    @State private var shareItem: RecordedRideShareItem?
    @State private var pendingExportCleanup: URL?

    private var currentLibrary: RideLibrary {
        if library.isDraft, archive.recordings.contains(where: { $0.id == id }) { return .saved }
        return library
    }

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
                    Text("The readings could not be opened.")
                } actions: {
                    Button("Try again") { loadAttempt += 1 }
                        .glassButton(prominent: true)
                }
            }
        }
        .navigationTitle(currentLibrary.isDraft ? "Review ride" : "Recorded ride")
        .navigationBarTitleDisplayMode(.inline)
        .background(Theme.background)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if currentLibrary.isDraft {
                        Button("Save ride", systemImage: "archivebox") { action = .save }
                    } else {
                        Button("Export ride", systemImage: "square.and.arrow.up") { action = .export }
                    }
                    Button(currentLibrary.deleteTitle, systemImage: "trash", role: .destructive) { confirmDeletion = true }
                } label: {
                    Label("Ride actions", systemImage: "ellipsis.circle")
                }
                .disabled(action != nil)
            }
        }
        .safeAreaInset(edge: .top) {
            if let action {
                ProgressView(L10n.text(action.progressText))
                    .card(12)
                    .padding(.horizontal, 16)
            }
        }
        .confirmationDialog(currentLibrary.confirmationTitle, isPresented: $confirmDeletion, titleVisibility: .visible) {
            Button(currentLibrary.deleteTitle, role: .destructive) { action = .delete }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(currentLibrary.confirmationMessage)
        }
        .alert("Ride action failed", isPresented: Binding(
            get: { actionError != nil }, set: { if !$0 { actionError = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(L10n.text(actionError ?? ""))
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
                    Text(L10n.format("%@ · %@ readings", RecordedRideFormatting.duration(ride.summary), ride.samples.count.formatted()))
                        .font(.subheadline)
                        .foregroundStyle(Theme.dim)
                    if ride.summary.isInterrupted {
                        Label("Recovered from an interrupted recording", systemImage: "arrow.clockwise.circle")
                            .font(.footnote)
                            .foregroundStyle(Theme.warn)
                    }
                    if currentLibrary.isDraft {
                        Button("Save ride", systemImage: "archivebox") { action = .save }
                            .glassButton(prominent: true)
                            .disabled(action != nil)
                            .padding(.top, 6)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()

                if ride.samples.isEmpty {
                    ContentUnavailableView("No readings saved", systemImage: "waveform.path")
                } else {
                    RecordedRideSummaryCard(overview: overview)
                    if !overview.metrics.isEmpty {
                        RecordedRideTrendView(ride: ride, metrics: overview.metrics, duration: overview.duration)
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
            let ride = try await archive.loadRide(id: id, isDraft: currentLibrary.isDraft)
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
            case .save:
                try await archive.saveDraft(id: id)
            case .export:
                let url = try await archive.exportRide(id: id)
                guard !Task.isCancelled else {
                    RideArchiveController.removeExport(url)
                    return
                }
                pendingExportCleanup = url
                shareItem = RecordedRideShareItem(url: url)
            case .delete:
                try await archive.deleteRide(id: id, isDraft: currentLibrary.isDraft)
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
        var observedEnd: TimeInterval = 0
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
            observedEnd = max(observedEnd, seconds)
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

        let duration = max(observedEnd, summary.endedAt?.timeIntervalSince(summary.startedAt) ?? 0)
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
            return L10n.format("Estimated energy covers %@ of the recording with known power direction. Gaps over 3 s are excluded.", signed)
        }
        if let magnitude = overview.coverage(of: overview.magnitudeEnergy.coveredSeconds) {
            return L10n.format("Estimated energy magnitude covers %@ of the recording. Power direction was unavailable for this estimate.", magnitude)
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
        case .watts: return L10n.text("Battery power")
        case .averageSpeed: return L10n.text("Average speed")
        case .heatLoss: return L10n.text("Estimated heat loss")
        case .temperatureRise: return L10n.text("Estimated temperature rise")
        case .property(let key, _):
            return Catalog.labels[key].map(L10n.text) ?? L10n.format("Property %@", key)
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

    var maximumGap: TimeInterval {
        if case .property = self { return 10 }
        return 3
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

private struct RecordedRideSeries: Sendable {
    struct Entry: Sendable {
        let sampleIndex: Int
        let elapsed: TimeInterval
        let segment: Int
    }

    let metric: RecordedRideMetric
    let timeline: [Entry]

    static func make(metric: RecordedRideMetric, samples: [RideTelemetrySample], startedAt: Date) -> Self {
        var timeline: [Entry] = []
        var needsSort = false
        var previous: TimeInterval?
        var segment = 0
        let gap = metric.maximumGap
        for (index, sample) in samples.enumerated() {
            if index.isMultiple(of: 1_024), Task.isCancelled { break }
            guard metric.value(in: sample)?.isFinite == true else { continue }
            let elapsed = max(0, sample.recordedAt.timeIntervalSince(startedAt))
            guard elapsed.isFinite else { continue }
            if let previous {
                if elapsed < previous { needsSort = true }
                if elapsed < previous || elapsed - previous > gap { segment += 1 }
            }
            timeline.append(Entry(sampleIndex: index, elapsed: elapsed, segment: segment))
            previous = elapsed
        }
        if needsSort, !Task.isCancelled {
            timeline.sort { $0.elapsed == $1.elapsed ? $0.sampleIndex < $1.sampleIndex : $0.elapsed < $1.elapsed }
        }
        return Self(metric: metric, timeline: timeline)
    }

    func indices(in window: ClosedRange<TimeInterval>) -> Range<Int> {
        boundary(at: window.lowerBound, after: false)..<boundary(at: window.upperBound, after: true)
    }

    func nearest(to time: TimeInterval, in range: Range<Int>) -> Entry? {
        guard !range.isEmpty else { return nil }
        let next = max(range.lowerBound, min(range.upperBound, boundary(at: time, after: false)))
        let candidates = [max(range.lowerBound, next - 1), min(next, range.upperBound - 1)]
        return candidates.map { timeline[$0] }.min { abs($0.elapsed - time) < abs($1.elapsed - time) }
    }

    private func boundary(at time: TimeInterval, after: Bool) -> Int {
        var lower = 0
        var upper = timeline.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            let elapsed = timeline[middle].elapsed
            if elapsed < time || (after && elapsed == time) { lower = middle + 1 }
            else { upper = middle }
        }
        return lower
    }
}

private struct RecordedRidePlot: Sendable {
    struct Point: Identifiable, Sendable {
        let id: Int
        let elapsed: TimeInterval
        let value: Double
        let segment: Int
    }

    let series: RecordedRideSeries
    let visible: Range<Int>
    let points: [Point]
    let low: Double
    let high: Double
    let isolatedPoints: Set<Int>

    var metric: RecordedRideMetric { series.metric }

    private init(series: RecordedRideSeries, visible: Range<Int>, points: [Point]) {
        self.series = series
        self.visible = visible
        self.points = points
        low = points.map(\.value).min() ?? 0
        high = points.map(\.value).max() ?? 0
        var counts: [Int: Int] = [:]
        for point in points { counts[point.segment, default: 0] += 1 }
        isolatedPoints = Set(points.lazy.filter { counts[$0.segment] == 1 }.map(\.id))
    }

    /// Smooth before downsampling. Only the visible interval uses drawing buckets.
    static func make(series: RecordedRideSeries, samples: [RideTelemetrySample], window: ClosedRange<TimeInterval>,
                     smoothingWindow: TimeInterval, bucketLimit: Int) -> Self {
        let visible = series.indices(in: window)
        guard !visible.isEmpty else { return Self(series: series, visible: visible, points: []) }
        var smoothingStart = visible.lowerBound
        var smoothed: [Double?] = []
        if smoothingWindow > 0 {
            // Include adjacent samples whose time cells can extend into the smoothing window.
            let padding = (smoothingWindow + series.metric.maximumGap) / 2
            let context = series.indices(in: (window.lowerBound - padding)...(window.upperBound + padding))
            smoothingStart = context.lowerBound
            let source = series.timeline[context].map { entry in
                ChartSmoothing.Point(time: entry.elapsed, value: series.metric.value(in: samples[entry.sampleIndex]),
                                     segment: entry.segment)
            }
            smoothed = ChartSmoothing.values(for: source, window: smoothingWindow, maximumGap: series.metric.maximumGap)
        }

        var points: [Point] = []
        var bucket: Bucket?
        var lastBucket = -1
        let span = window.upperBound - window.lowerBound
        for index in visible {
            if index.isMultiple(of: 1_024), Task.isCancelled { break }
            let entry = series.timeline[index]
            let value = smoothed.isEmpty ? series.metric.value(in: samples[entry.sampleIndex]) : smoothed[index - smoothingStart]
            guard let value, value.isFinite else { continue }
            let position = (entry.elapsed - window.lowerBound) / span
            let target = min(bucketLimit - 1, Int(max(0, position) * Double(bucketLimit)))
            if target != lastBucket {
                if let bucket { points.append(contentsOf: bucket.points) }
                bucket = nil
                lastBucket = target
            }

            let point = Point(id: entry.sampleIndex, elapsed: entry.elapsed, value: value, segment: entry.segment)
            if bucket == nil { bucket = Bucket(point) }
            else { bucket?.add(point) }
        }
        if let bucket { points.append(contentsOf: bucket.points) }
        return Self(series: series, visible: visible, points: points)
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
                .sorted { $0.elapsed == $1.elapsed ? $0.id < $1.id : $0.elapsed < $1.elapsed }
        }
    }
}

private struct RecordedRideTrendView: View {
    private struct DrawingKey: Hashable, Sendable {
        let metrics: [RecordedRideMetric]
        let viewport: RideChartViewport
        let smoothing: ChartSmoothingLevel
    }

    private struct Drawing {
        let key: DrawingKey
        let plots: [RecordedRidePlot]
    }

    @Environment(\.appAppearance) private var appearance
    @AppStorage(ChartSmoothingLevel.preferenceKey) private var smoothing: ChartSmoothingLevel = .off
    let ride: RideRecording
    let metrics: [RecordedRideMetric]
    @State private var metric: RecordedRideMetric
    @State private var overlays: [RecordedRideMetric] = []
    @State private var series: [RecordedRideSeries] = []
    @State private var drawing: Drawing?
    @State private var viewport: RideChartViewport
    @State private var pendingPan: TimeInterval?
    @State private var selectedSeconds: Double?

    init(ride: RideRecording, metrics: [RecordedRideMetric], duration: TimeInterval) {
        self.ride = ride
        self.metrics = metrics
        _metric = State(initialValue: metrics.first ?? .watts)
        _viewport = State(initialValue: RideChartViewport(duration: duration))
    }

    private var selectedMetrics: [RecordedRideMetric] { [metric] + overlays.filter { $0 != metric } }

    private var drawingKey: DrawingKey? {
        guard series.map(\.metric) == selectedMetrics else { return nil }
        return DrawingKey(metrics: selectedMetrics, viewport: viewport, smoothing: smoothing)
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
            Picker("Chart smoothing", selection: $smoothing) {
                ForEach(ChartSmoothingLevel.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            zoomControls
            if let drawing, drawing.key == drawingKey {
                if drawing.plots.contains(where: { !$0.points.isEmpty }) {
                    trend(drawing.plots)
                } else {
                    Text("No readings in this time window.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                        .frame(maxWidth: .infinity, minHeight: 160)
                }
            } else {
                ProgressView("Preparing chart…")
                    .frame(maxWidth: .infinity, minHeight: 160)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .onChange(of: metric) { _, selected in overlays.removeAll { $0 == selected } }
        .task(id: selectedMetrics) { await updateSeries() }
        .task(id: drawingKey) {
            if let drawingKey { await updatePlots(for: drawingKey) }
        }
    }

    @MainActor
    private func updateSeries() async {
        selectedSeconds = nil
        let sampleData = ride.samples
        let startedAt = ride.summary.startedAt
        let selected = selectedMetrics
        let job = Task.detached(priority: .userInitiated) {
            selected.map { RecordedRideSeries.make(metric: $0, samples: sampleData, startedAt: startedAt) }
        }
        let result = await withTaskCancellationHandler {
            await job.value
        } onCancel: {
            job.cancel()
        }
        if !Task.isCancelled { series = result }
    }

    @MainActor
    private func updatePlots(for key: DrawingKey) async {
        let sampleData = ride.samples
        let indexed = series
        let job = Task.detached(priority: .userInitiated) {
            indexed.map {
                RecordedRidePlot.make(series: $0, samples: sampleData, window: key.viewport.window,
                                      smoothingWindow: key.smoothing.window, bucketLimit: 120 / indexed.count)
            }
        }
        let plots = await withTaskCancellationHandler {
            await job.value
        } onCancel: {
            job.cancel()
        }
        if !Task.isCancelled { drawing = Drawing(key: key, plots: plots) }
    }

    private var zoomControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    zoom(by: 2, around: zoomAnchor)
                } label: {
                    Label("Zoom in", systemImage: "plus.magnifyingglass")
                }
                .disabled(!viewport.canZoomIn)
                Button {
                    zoom(by: 0.5, around: zoomAnchor)
                } label: {
                    Label("Zoom out", systemImage: "minus.magnifyingglass")
                }
                .disabled(!viewport.canZoomOut)
                Button {
                    pendingPan = nil
                    viewport.reset()
                } label: {
                    Label("Reset zoom", systemImage: "arrow.counterclockwise")
                }
                .disabled(!viewport.canZoomOut)
            }
            .labelStyle(.iconOnly)
            .glassButton()

            let start = pendingPan ?? viewport.start
            let end = min(viewport.duration, start + viewport.span)
            Text(L10n.format("Visible window · %@ to %@", RecordedRideFormatting.elapsed(start),
                            RecordedRideFormatting.elapsed(end)))
                .font(.footnote)
                .foregroundStyle(Theme.dim)
                .monospacedDigit()

            if viewport.latestStart > 0 {
                Slider(value: panPosition, in: 0...viewport.latestStart, label: { Text("Pan through ride") }, onEditingChanged: editPan)
                .accessibilityValue(RecordedRideFormatting.elapsed(start))
            }
        }
    }

    private var zoomAnchor: TimeInterval { selectedSeconds ?? viewport.start + viewport.span / 2 }

    private var panPosition: Binding<Double> {
        Binding(get: { pendingPan ?? viewport.start }, set: { position in
            if pendingPan != nil { pendingPan = position }
            else { pan(to: position) }
        })
    }

    private func editPan(_ editing: Bool) {
        if editing {
            pendingPan = viewport.start
        } else if let position = pendingPan {
            pendingPan = nil
            pan(to: position)
        }
    }

    private func pan(to position: TimeInterval) {
        viewport.pan(to: position)
        clearCursorOutsideWindow()
    }

    private func zoom(by factor: Double, around anchor: TimeInterval) {
        pendingPan = nil
        viewport.zoom(by: factor, around: anchor)
        clearCursorOutsideWindow()
    }

    private func clearCursorOutsideWindow() {
        if let selectedSeconds, !viewport.window.contains(selectedSeconds) { self.selectedSeconds = nil }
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
                Text("Each line uses 0–100% of its own visible range. Readings use their original units.")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
            }
            if smoothing != .off {
                Text("Lines are smoothed. The cursor shows the original readings.")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
            }
            if let selectedSeconds {
                Text(L10n.format("Nearest readings · %@", RecordedRideFormatting.elapsed(selectedSeconds, includeMilliseconds: viewport.span < 5)))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.accent.color)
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
        let lastVisible = plot.visible.last.map { plot.series.timeline[$0].sampleIndex }
        let readingIndex = selectedSeconds == nil ? lastVisible : selectedIndex(in: plot)
        return HStack(alignment: .top, spacing: 8) {
            legendLine(index)
                .padding(.top, 7)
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
                        .foregroundStyle(appearance.accent.color)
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
        let axis: ClosedRange<Double> = comparison ? 0...100 : axisRange(for: plots.first)
        return Chart {
            ForEach(plots.indices, id: \.self) { index in
                marks(for: plots[index], index: index, comparison: comparison)
            }
            if let selectedSeconds {
                RuleMark(x: .value(L10n.text("Selected time"), selectedSeconds))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .foregroundStyle(appearance.accent.color.opacity(0.6))
                    .accessibilityHidden(true)
            }
        }
        .chartXScale(domain: viewport.window)
        .chartYScale(domain: axis)
        .chartXSelection(value: $selectedSeconds)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: viewport.span < 5 ? 3 : 4)) { tick in
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel {
                    if let seconds = tick.as(Double.self) {
                        Text(RecordedRideFormatting.elapsed(seconds, includeMilliseconds: viewport.span < 5))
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
        .accessibilityLabel(comparison ? L10n.format("Comparison of %@", plots.map { $0.metric.title }.joined(separator: ", ")) : metric.optionLabel)
        .simultaneousGesture(
            MagnifyGesture().onEnded { value in
                let anchor = viewport.start + Double(value.startAnchor.x) * viewport.span
                zoom(by: Double(value.magnification), around: anchor)
            }
        )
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
                x: .value(L10n.text("Elapsed time"), point.elapsed),
                y: .value(plot.metric.title, value),
                series: .value(L10n.text("Series"), "\(index).\(point.segment)")
            )
            .lineStyle(seriesStroke(index))
            .foregroundStyle(color)
            if plot.points.count <= 40 || isolated.contains(point.id) {
                PointMark(x: .value(L10n.text("Elapsed time"), point.elapsed), y: .value(plot.metric.title, value))
                    .symbolSize(12)
                    .foregroundStyle(color)
            }
        }
        if smoothing == .off, let index = selectedIndex(in: plot), let value = plot.metric.value(in: ride.samples[index]) {
            PointMark(x: .value(L10n.text("Selected time"), elapsed(for: index)),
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
        guard let selectedSeconds,
              let closest = plot.series.nearest(to: selectedSeconds, in: plot.visible),
              abs(closest.elapsed - selectedSeconds) <= 3 else { return nil }
        return closest.sampleIndex
    }

    private func elapsed(for index: Int) -> TimeInterval {
        max(0, ride.samples[index].recordedAt.timeIntervalSince(ride.summary.startedAt))
    }

    private func lineColor(_ index: Int) -> Color {
        switch index {
        case 0: return appearance.accent.color
        case 1: return appearance.accent.color.opacity(0.88)
        default: return appearance.accent.color.opacity(0.76)
        }
    }

    private func seriesStroke(_ index: Int) -> StrokeStyle {
        let dash: [CGFloat]
        switch index {
        case 0: dash = []
        case 1: dash = [7, 4]
        default: dash = [1, 4]
        }
        return StrokeStyle(lineWidth: 2, lineCap: .round, dash: dash)
    }

    private func legendLine(_ index: Int) -> some View {
        Path { path in
            path.move(to: CGPoint(x: 1, y: 1))
            path.addLine(to: CGPoint(x: 27, y: 1))
        }
        .stroke(lineColor(index), style: seriesStroke(index))
        .frame(width: 28, height: 2)
        .accessibilityHidden(true)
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
                Text(L10n.format("Readings %@–%@ of %@", (firstIndex + 1).formatted(), endIndex.formatted(), ride.samples.count.formatted()))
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
                Text(L10n.format("Page %@ of %@", (page + 1).formatted(), pageCount.formatted()))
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
                .accessibilityValue(L10n.format("Page %@", (page + 1).formatted()))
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
                            LabeledContent("Power direction", value: L10n.text(directionKnown ? "Known" : "Unavailable"))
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
        let title = Catalog.labels[sample.propertyKey] ?? sample.propertyName
        return title.map(L10n.text) ?? L10n.format("Property %@", sample.propertyKey)
    }

    static func reading(_ sample: RideTelemetrySample) -> String {
        if sample.unit != nil, let number = sample.normalizedNumber {
            return self.number(number, unit: sample.unit)
        }
        return rawValue(sample)
    }

    static func rawValue(_ sample: RideTelemetrySample) -> String {
        guard !Catalog.sensitive.contains(sample.propertyKey) else { return L10n.text("Hidden") }
        switch sample.value {
        case .boolean(let value): return L10n.text(value ? "On" : "Off")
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
        guard let end = summary.endedAt else { return L10n.text("End time unavailable") }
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
