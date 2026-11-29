import Combine
import Foundation
import Solta5Core

/// Fast-changing measurements are observed by their own views, independently of navigation and settings.
@MainActor
final class LiveScooterTelemetry: ObservableObject {
    struct Reading: Equatable {
        var speed: Double?
        var voltage: Double?
        var current: Double?
        var electricalWatts: Double?
        var powerDirectionKnown = false
        var speedHasSample = false
        var powerHasSample = false
        var estimatedHeatLossWatts: Double?
        var estimatedTemperatureRiseCelsius: Double?
    }

    static let fastKeys: Set<String> = ["2.1", "1.4", "1.5", "1.6"]
    private static let chargeKey = "3.10"
    private static let motionKey = "2.7"
    private let freshness: TimeInterval = 3

    @Published private(set) var reading = Reading()
    let performanceHistory = PerformanceHistory()
    private(set) var latestProperties: [String: FormattedProperty] = [:]
    private var receivedAt: [String: TimeInterval] = [:]
    private var speedKph: Double?
    private var isCharging = false
    private var isMoving = false
    private var estimator = MotorTelemetryEstimator()

    func reset() {
        latestProperties.removeAll()
        receivedAt.removeAll()
        speedKph = nil
        isCharging = false
        isMoving = false
        estimator = MotorTelemetryEstimator()
        publish(Reading())
    }

    func record(_ property: FormattedProperty, unitMultiplier: Double) {
        let now = ProcessInfo.processInfo.systemUptime
        let key = property.key
        guard let value = property.num else {
            if Self.fastKeys.contains(key), latestProperties[key] == nil { latestProperties[key] = property }
            return
        }
        if key == Self.chargeKey {
            isCharging = value != 0
        } else if key == Self.motionKey {
            isMoving = value != 0
        } else {
            latestProperties[key] = property
            if key == "2.1" { speedKph = value / unitMultiplier }
        }
        receivedAt[key] = now
        update(at: now, unitMultiplier: unitMultiplier, integrateHeat: key == "1.5" || key == Self.chargeKey)
    }

    func expire(unitMultiplier: Double) {
        update(at: ProcessInfo.processInfo.systemUptime, unitMultiplier: unitMultiplier, integrateHeat: false)
    }

    private func update(at now: TimeInterval, unitMultiplier: Double, integrateHeat: Bool) {
        func fresh(_ key: String) -> Double? {
            guard let ts = receivedAt[key], now - ts <= freshness else { return nil }
            return latestProperties[key]?.num
        }

        var next = reading
        let recentSpeedKph = fresh("2.1") == nil ? nil : speedKph
        next.speed = recentSpeedKph.map { $0 * unitMultiplier }
        next.voltage = fresh("1.4")
        next.current = fresh("1.5")
        let watts = fresh("1.6").flatMap { $0 >= 0 ? $0 : nil }
        let calculatedWatts = next.voltage.flatMap { v in next.current.map { v * $0 } }
        let pairIsClose: Bool
        if let currentTime = receivedAt["1.5"], let pairedTime = receivedAt[watts == nil ? "1.4" : "1.6"] {
            pairIsClose = abs(currentTime - pairedTime) < 2
        } else {
            pairIsClose = false
        }
        if let watts {
            // The device reports unsigned power. Only use a recent, consistent current to infer direction.
            let agrees = pairIsClose && (calculatedWatts.map { abs(abs($0) - watts) <= max(5, watts * 0.30) } ?? false)
            next.powerDirectionKnown = agrees && next.current != 0
            next.electricalWatts = next.powerDirectionKnown && (next.current ?? 0) < 0 ? -watts : watts
        } else {
            next.powerDirectionKnown = pairIsClose && calculatedWatts != nil
            next.electricalWatts = next.powerDirectionKnown ? calculatedWatts : nil
        }
        next.speedHasSample = next.speedHasSample || next.speed != nil
        next.powerHasSample = next.powerHasSample || next.electricalWatts != nil

        if integrateHeat, let current = next.current {
            let stationary = !isMoving && (receivedAt[Self.motionKey].map { now - $0 <= 5 } ?? false)
            let heat = estimator.update(voltage: next.voltage, current: current,
                                        speedKph: stationary ? 0 : recentSpeedKph, at: now,
                                        isCharging: isCharging && now - (receivedAt[Self.chargeKey] ?? 0) <= 10)
            next.estimatedHeatLossWatts = heat.estimatedHeatLossWatts
            next.estimatedTemperatureRiseCelsius = heat.estimatedTemperatureRiseCelsius
        } else if next.current == nil {
            next.estimatedHeatLossWatts = nil
            next.estimatedTemperatureRiseCelsius = nil
        }
        performanceHistory.record(batteryWatts: next.electricalWatts, averageSpeedKph: recentSpeedKph,
                                  temperatureRiseCelsius: next.estimatedTemperatureRiseCelsius, at: now)
        publish(next)
    }

    private func publish(_ next: Reading) {
        if reading != next { reading = next }
    }
}
