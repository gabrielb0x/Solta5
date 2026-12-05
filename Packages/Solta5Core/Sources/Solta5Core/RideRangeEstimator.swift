import Foundation

/// Estimates road range from recent energy use over measured odometer intervals.
/// Power and odometer readings share a monotonic clock and can arrive independently.
public struct RideRangeEstimator: Sendable {
    public struct Estimate: Sendable, Equatable {
        public let kilometers: Double
        public let wattHoursPerKilometer: Double
    }

    private struct PowerSample: Sendable {
        let time: TimeInterval
        let watts: Double
    }

    private struct DistanceSample: Sendable {
        let time: TimeInterval
        let odometerKm: Double
    }

    private struct Interval: Sendable {
        let start: TimeInterval
        let end: TimeInterval
        let kilometers: Double
        let moving: Bool?
    }

    private struct Consumption: Sendable {
        var kilometers = 0.0
        var dischargedWh = 0.0
        var regeneratedWh = 0.0

        mutating func add(kilometers: Double, dischargedWh: Double, regeneratedWh: Double, horizon: Double) {
            let retention = exp(-kilometers / horizon)
            self.kilometers = self.kilometers * retention + kilometers
            self.dischargedWh = self.dischargedWh * retention + dischargedWh
            self.regeneratedWh = self.regeneratedWh * retention + regeneratedWh
        }

        var rate: Double? {
            guard kilometers > 0, dischargedWh > 0 else { return nil }
            // A long descent cannot make recent consumption arbitrarily small.
            let credit = min(regeneratedWh, dischargedWh * 0.25)
            return (dischargedWh - credit) / kilometers
        }
    }

    private static let maximumPowerGap: TimeInterval = 3
    private static let maximumDistanceGap: TimeInterval = 4
    private static let pairingWindow: TimeInterval = 10
    private static let resetGap: TimeInterval = 60
    private static let rideStopDuration: TimeInterval = 60
    private static let minimumMovingTime: TimeInterval = 90
    private static let maximumUnconfirmedMotionTime: TimeInterval = 30
    private static let minimumDistance = 0.5
    // BLE 2.7.0_0015 publishes sumMileage in 100 m steps, regardless of poll cadence.
    private static let odometerStep = 0.1
    private static let distanceEpsilon = 1e-8
    private static let minimumConsumption = 8.0
    private static let chargeReserve = 5.0

    private var latestPowerAt: TimeInterval?
    private var latestDistanceAt: TimeInterval?
    private var latestAlignedAt: TimeInterval?
    private var power: [PowerSample] = []
    private var pendingIntervals: [Interval] = []
    private var lastDistance: DistanceSample?
    private var stationarySince: TimeInterval?
    private var waitingForDeparture = false
    private var charging = false
    private var movingTime: TimeInterval = 0
    private var unconfirmedMotionTime: TimeInterval = 0
    private var tripDistance = 0.0
    private var recent = Consumption()
    private var longer = Consumption()

    public init() {}

    /// Send signed battery-side watts from a coherent voltage and current pair.
    /// Positive values discharge the pack. Missing samples break the integration.
    public mutating func recordPower(watts: Double?, isCharging: Bool, at time: TimeInterval) {
        guard time.isFinite, latestPowerAt.map({ time > $0 }) ?? true else { return }
        latestPowerAt = time
        if isCharging {
            if !charging { clearHistory() }
            charging = true
            return
        }
        charging = false
        expireIfUnobserved(at: time)
        guard let watts, (-5_000...5_000).contains(watts) else {
            power.removeAll(keepingCapacity: true)
            return
        }
        if let latest = power.last, time - latest.time > Self.maximumPowerGap {
            power.removeAll(keepingCapacity: true)
        }
        power.append(PowerSample(time: time, watts: watts))
        let expired = power.prefix { time - $0.time > Self.pairingWindow }.count
        let excess = max(0, power.count - 128)
        if max(expired, excess) > 0 { power.removeFirst(max(expired, excess)) }
        registerAlignedIntervals()
    }

    /// Send a new total odometer reading in kilometers and the movement state, if fresh.
    /// The odometer still detects movement when the scooter's movement state is missing.
    public mutating func recordDistance(odometerKm: Double, moving: Bool?, at time: TimeInterval) {
        guard time.isFinite, odometerKm.isFinite, odometerKm >= 0,
              latestDistanceAt.map({ time > $0 }) ?? true else { return }
        latestDistanceAt = time
        guard !charging else { return }
        expireIfUnobserved(at: time)
        let sample = DistanceSample(time: time, odometerKm: odometerKm)
        let previous = lastDistance
        defer { lastDistance = sample }
        guard let previous else { return }
        let seconds = time - previous.time
        let kilometers = odometerKm - previous.odometerKm
        // A step can arrive immediately after a poll that still saw the old value.
        guard kilometers >= 0,
              kilometers <= Self.odometerStep + Self.distanceEpsilon + seconds * 80 / 3_600 else {
            clearHistory()
            return
        }
        let measuredMovement = moving == true || kilometers > 0
        if waitingForDeparture {
            if measuredMovement { clearHistory() }
            return
        }
        guard seconds <= Self.maximumDistanceGap else {
            stationarySince = moving == false && !measuredMovement ? time : nil
            return
        }
        if measuredMovement || moving == nil {
            stationarySince = nil
        } else {
            let stoppedAt = stationarySince ?? time
            stationarySince = stoppedAt
            if time - stoppedAt >= Self.rideStopDuration {
                waitingForDeparture = true
                return
            }
        }
        pendingIntervals.append(Interval(start: previous.time, end: time, kilometers: kilometers,
                                         moving: moving))
        let expired = pendingIntervals.prefix { interval in time - interval.end > Self.pairingWindow }.count
        let excess = max(0, pendingIntervals.count - 16)
        if max(expired, excess) > 0 { pendingIntervals.removeFirst(max(expired, excess)) }
        registerAlignedIntervals()
    }

    /// Uses an externally sourced full-charge capacity and a five-point charge reserve.
    /// A valid health percentage reduces capacity. A cold pack gets an additional allowance.
    public func estimate(
        stateOfCharge: Double?, capacityWh: Double, batteryHealthPercent: Double?, batteryTemperatureC: Double?
    ) -> Estimate? {
        guard let stateOfCharge, (0...100).contains(stateOfCharge), capacityWh.isFinite, capacityWh > 0,
              tripDistance + Self.distanceEpsilon >= Self.minimumDistance,
              movingTime >= Self.minimumMovingTime, longer.dischargedWh >= 2,
              let recentRate = recent.rate, let longRate = longer.rate else { return nil }
        let health = batteryHealthPercent.flatMap { (1...100).contains($0) ? $0 / 100 : nil } ?? 1
        let coldAllowance = batteryTemperatureC.flatMap { temperature -> Double? in
            guard (-40...80).contains(temperature) else { return nil }
            return 1 - min(0.25, max(0, 15 - temperature) * 0.01)
        } ?? 1
        let usableFraction = max(0, stateOfCharge - Self.chargeReserve) / 100
        let rate = max(Self.minimumConsumption, 0.65 * recentRate + 0.35 * longRate)
        let range = capacityWh * usableFraction * health * coldAllowance / rate
        return Estimate(kilometers: range, wattHoursPerKilometer: rate)
    }

    private mutating func registerAlignedIntervals() {
        guard let first = power.first, let last = power.last else { return }
        var processed = 0
        for interval in pendingIntervals {
            guard interval.end <= last.time else { break }
            processed += 1
            guard interval.start >= first.time else { continue }
            let energy = alignedEnergy(interval)
            if latestAlignedAt != interval.start || interval.moving == false { unconfirmedMotionTime = 0 }
            let seconds = interval.end - interval.start
            if interval.moving == true || (interval.moving == false && interval.kilometers > 0) {
                movingTime += seconds
            } else if interval.moving == nil {
                unconfirmedMotionTime = min(Self.maximumUnconfirmedMotionTime, unconfirmedMotionTime + seconds)
            }
            if interval.kilometers > 0 {
                // Progress confirms some movement during the plateau if the motion property was missing.
                movingTime += unconfirmedMotionTime
                unconfirmedMotionTime = 0
            }
            latestAlignedAt = interval.end
            tripDistance += interval.kilometers
            recent.add(kilometers: interval.kilometers, dischargedWh: energy.draw, regeneratedWh: energy.recovered, horizon: 0.6)
            longer.add(kilometers: interval.kilometers, dischargedWh: energy.draw, regeneratedWh: energy.recovered, horizon: 3)
        }
        if processed > 0 { pendingIntervals.removeFirst(processed) }
    }

    private func alignedEnergy(_ interval: Interval) -> (draw: Double, recovered: Double) {
        var draw = 0.0
        var recovered = 0.0
        for (first, last) in zip(power, power.dropFirst()) {
            let from = max(first.time, interval.start)
            let to = min(last.time, interval.end)
            guard to > from else { continue }
            let span = last.time - first.time
            let change = last.watts - first.watts
            let start = first.watts + change * ((from - first.time) / span)
            let end = first.watts + change * ((to - first.time) / span)
            draw += Self.positiveWattHours(from: start, to: end, seconds: to - from)
            recovered += Self.positiveWattHours(from: -start, to: -end, seconds: to - from)
        }
        return (draw, recovered)
    }

    private mutating func expireIfUnobserved(at time: TimeInterval) {
        if !waitingForDeparture, let latestAlignedAt, time - latestAlignedAt > Self.resetGap {
            clearHistory()
        }
    }

    private mutating func clearHistory() {
        latestAlignedAt = nil
        power.removeAll(keepingCapacity: true)
        pendingIntervals.removeAll(keepingCapacity: true)
        lastDistance = nil
        stationarySince = nil
        waitingForDeparture = false
        movingTime = 0
        unconfirmedMotionTime = 0
        tripDistance = 0
        recent = Consumption()
        longer = Consumption()
    }

    private static func positiveWattHours(from start: Double, to end: Double, seconds: TimeInterval) -> Double {
        guard start > 0 || end > 0 else { return 0 }
        if start >= 0, end >= 0 { return (start + end) / 2 * seconds / 3_600 }
        let positive = max(start, end)
        let fraction = positive / abs(end - start)
        return positive / 2 * seconds * fraction / 3_600
    }
}
