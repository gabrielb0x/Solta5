import Foundation

public struct PerformanceSample: Identifiable, Equatable, Sendable {
    public let elapsedSeconds: TimeInterval
    /// Signed when direction is available. Otherwise this is the battery's power magnitude.
    public let batteryWatts: Double?
    public let averageSpeedKph: Double?
    public let temperatureRiseCelsius: Double?

    public var id: TimeInterval { elapsedSeconds }

    fileprivate var hasValues: Bool {
        batteryWatts != nil || averageSpeedKph != nil || temperatureRiseCelsius != nil
    }
}

public struct PerformanceSnapshot: Equatable, Sendable {
    public fileprivate(set) var samples: [PerformanceSample] = []
    public fileprivate(set) var elapsedSeconds: TimeInterval = 0
    public fileprivate(set) var peakBatteryWatts: Double?
    public fileprivate(set) var peakAverageSpeedKph: Double?
    public fileprivate(set) var peakTemperatureRiseCelsius: Double?

    public init() {}
}

/// Session statistics follow incoming telemetry while the chart is sampled once per second.
public struct PerformanceSession: Sendable {
    public private(set) var snapshot = PerformanceSnapshot()
    public static let historyDuration: TimeInterval = 120
    private static let sampleInterval: TimeInterval = 1

    private var startedAt: TimeInterval?
    private var latestTime: TimeInterval?

    public init() {}

    public mutating func begin(at now: TimeInterval) {
        guard now.isFinite else { return }
        snapshot = PerformanceSnapshot()
        startedAt = now
        latestTime = now
    }

    /// Returns true when the history earns a new chart point.
    @discardableResult
    public mutating func record(batteryWatts: Double?, averageSpeedKph: Double?,
                                temperatureRiseCelsius: Double?, at now: TimeInterval) -> Bool {
        guard let startedAt, let latestTime, now.isFinite, now >= latestTime else { return false }
        self.latestTime = now
        let elapsed = now - startedAt
        let sample = PerformanceSample(elapsedSeconds: elapsed,
                                       batteryWatts: batteryWatts.filterFinite(),
                                       averageSpeedKph: averageSpeedKph.nonnegative(),
                                       temperatureRiseCelsius: temperatureRiseCelsius.nonnegative())
        Self.updatePeak(&snapshot.peakBatteryWatts, with: sample.batteryWatts.map(abs))
        Self.updatePeak(&snapshot.peakAverageSpeedKph, with: sample.averageSpeedKph)
        Self.updatePeak(&snapshot.peakTemperatureRiseCelsius, with: sample.temperatureRiseCelsius)

        if let last = snapshot.samples.last?.elapsedSeconds {
            guard elapsed - last >= Self.sampleInterval else { return false }
            if elapsed - last > 2 * Self.sampleInterval {
                // A paused or suspended app can wake on a new reading without a missing-data tick.
                snapshot.samples.append(PerformanceSample(elapsedSeconds: last + Self.sampleInterval,
                                                         batteryWatts: nil, averageSpeedKph: nil,
                                                         temperatureRiseCelsius: nil))
            }
        } else if !sample.hasValues {
            return false
        }
        snapshot.elapsedSeconds = elapsed
        snapshot.samples.append(sample)
        let cutoff = elapsed - Self.historyDuration
        if let first = snapshot.samples.firstIndex(where: { $0.elapsedSeconds >= cutoff }), first > 0 {
            snapshot.samples.removeFirst(first)
        }
        return true
    }

    public mutating func finish(at now: TimeInterval) {
        guard let startedAt, let latestTime, now.isFinite, now >= latestTime else { return }
        if !snapshot.samples.isEmpty { snapshot.elapsedSeconds = now - startedAt }
        self.startedAt = nil
        self.latestTime = nil
    }

    private static func updatePeak(_ peak: inout Double?, with sample: Double?) {
        if let sample, sample >= (peak ?? 0) { peak = sample }
    }
}

private extension Optional where Wrapped == Double {
    func filterFinite() -> Double? { flatMap { $0.isFinite ? $0 : nil } }
    func nonnegative() -> Double? { filterFinite().flatMap { $0 >= 0 ? $0 : nil } }
}
