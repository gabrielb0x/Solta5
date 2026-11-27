import Foundation

public struct MotorTelemetry: Equatable, Sendable {
    public enum Flow: Equatable, Sendable {
        case consumption
        case returningEnergy
        case charging
        case idle
    }

    /// DC power at the battery. Positive means discharge, negative means energy entering the pack.
    public let electricalWatts: Double?
    public let flow: Flow?
    /// Modeled motor losses, in watts of heat.
    public let estimatedHeatLossWatts: Double?
    /// Modeled temperature rise from the start of continuous observations.
    public let estimatedTemperatureRiseCelsius: Double?
}

/// A first-order thermal approximation driven by pack current and optional wheel speed.
/// Coefficients are uncalibrated. Phase current, winding temperature and ambient temperature
/// are unavailable, so the model estimates the additional heat from observed load.
public struct MotorTelemetryEstimator: Sendable {
    // The pack-side current is a proxy for phase current, so this is an equivalent resistance.
    private static let equivalentResistance = 0.10 // Ω
    // Approximate speed-dependent iron and bearing losses. Tire losses heat the tire.
    private static let rotationLossAt25Kph = 12.0 // W
    private static let thermalCapacity = 500.0 // J/K
    private static let stillAirConductance = 0.90 // W/K
    private static let motionConductancePerKph = 0.025 // (W/K)/(km/h)
    private static let maximumSampleGap: TimeInterval = 5

    private struct HeatSample: Sendable {
        let timestamp: TimeInterval
        let heatLossWatts: Double
        let conductance: Double
    }

    private var latestTimestamp: TimeInterval?
    private var previousHeatSample: HeatSample?
    private var temperatureRise: Double?

    public init() {}

    /// Supply monotonic seconds, volts, amps and km/h. Positive current discharges the pack.
    /// The charger flag distinguishes mains charging from energy returned by the motor.
    public mutating func update(
        voltage: Double?,
        current: Double?,
        speedKph: Double?,
        at timestamp: TimeInterval,
        isCharging: Bool = false
    ) -> MotorTelemetry {
        guard timestamp.isFinite, latestTimestamp.map({ timestamp >= $0 }) ?? true else {
            return MotorTelemetry(electricalWatts: nil, flow: nil, estimatedHeatLossWatts: nil,
                                  estimatedTemperatureRiseCelsius: nil)
        }
        latestTimestamp = timestamp

        let current = current.flatMap { $0.isFinite ? $0 : nil }
        let electricalWatts = Self.packWatts(voltage: voltage, current: current)
        let flow = electricalWatts.map { watts -> MotorTelemetry.Flow in
            if watts > 0 { return .consumption }
            if watts < 0 { return isCharging ? .charging : .returningEnergy }
            return .idle
        }

        let speed = Self.validSpeed(speedKph)
        let loss: Double?
        if isCharging {
            loss = 0
        } else if let current {
            let rotationFactor = speed / 25
            let watts = Self.equivalentResistance * current * current
                + Self.rotationLossAt25Kph * rotationFactor * rotationFactor
            loss = watts.isFinite ? watts : nil
        } else {
            loss = nil
        }

        let temperatureRise = loss.flatMap { loss in
            integrate(HeatSample(timestamp: timestamp, heatLossWatts: loss,
                                 conductance: Self.stillAirConductance + speed * Self.motionConductancePerKph))
        }

        return MotorTelemetry(electricalWatts: electricalWatts, flow: flow,
                              estimatedHeatLossWatts: loss, estimatedTemperatureRiseCelsius: temperatureRise)
    }

    private static func packWatts(voltage: Double?, current: Double?) -> Double? {
        guard let voltage, voltage.isFinite, voltage > 0, let current else { return nil }
        let watts = voltage * current
        guard watts.isFinite else { return nil }
        return watts == 0 ? 0 : watts
    }

    private static func validSpeed(_ speed: Double?) -> Double {
        guard let speed, speed.isFinite, speed >= 0 else { return 0 }
        return speed
    }

    private mutating func integrate(_ sample: HeatSample) -> Double? {
        defer { previousHeatSample = sample }

        if let previousHeatSample {
            let interval = sample.timestamp - previousHeatSample.timestamp
            if interval > 0, interval <= Self.maximumSampleGap {
                // Exact solution of C·dΔT/dt = P_loss − G·ΔT over the prior sample's interval.
                let fraction = -expm1(-previousHeatSample.conductance * interval / Self.thermalCapacity)
                let heating = previousHeatSample.heatLossWatts * (fraction / previousHeatSample.conductance)
                temperatureRise = (temperatureRise ?? 0) * (1 - fraction) + heating
            } else if interval > Self.maximumSampleGap {
                // The motor may have heated or cooled while unseen. Start a new baseline.
                temperatureRise = nil
            }
        }

        return temperatureRise
    }
}
