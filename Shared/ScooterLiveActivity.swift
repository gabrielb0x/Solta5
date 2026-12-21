import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

enum ScooterActivityMetric: String, Codable, Hashable, CaseIterable, Identifiable {
    case averageSpeed, battery, batteryCapacity, power, range, tripDistance, voltage, current, batteryTemperature

    var id: Self { self }

    var titleKey: String {
        switch self {
        case .averageSpeed: "Average speed"
        case .battery: "Battery"
        case .batteryCapacity: "Remaining capacity"
        case .power: "Battery power"
        case .range: "Estimated range"
        case .tripDistance: "Trip distance"
        case .voltage: "Voltage"
        case .current: "Current"
        case .batteryTemperature: "Battery temperature"
        }
    }

    var symbol: String {
        switch self {
        case .averageSpeed: "gauge.with.dots.needle.67percent"
        case .battery: "battery.75percent"
        case .batteryCapacity: "battery.100percent"
        case .power: "bolt.fill"
        case .range: "road.lanes"
        case .tripDistance: "point.topleft.down.to.point.bottomright.curvepath"
        case .voltage: "bolt.circle"
        case .current: "waveform.path"
        case .batteryTemperature: "thermometer.medium"
        }
    }

    var decimalPlaces: Int {
        switch self {
        case .averageSpeed, .range, .tripDistance, .voltage, .current: 1
        default: 0
        }
    }
}

struct ScooterActivityPreferences: Codable, Equatable {
    var enabled = false
    var leading: ScooterActivityMetric = .battery
    var trailing: ScooterActivityMetric = .range
    var detail: ScooterActivityMetric = .power
    var useAppAccent = true
}

struct ScooterActivityColor: Codable, Hashable {
    let red: Double
    let green: Double
    let blue: Double
}

struct ScooterActivityReading: Codable, Hashable {
    let metric: ScooterActivityMetric
    let value: Double?
    let unit: String

    init(metric: ScooterActivityMetric, value: Double?, unit: String) {
        self.metric = metric
        self.unit = unit
        let scale = pow(10.0, Double(metric.decimalPlaces))
        // Quantize at display precision so insignificant changes don't trigger updates.
        self.value = value.flatMap { reading in
            let scaled = reading * scale
            return scaled.isFinite ? scaled.rounded() / scale : nil
        }
    }

    func numberText(locale: Locale = .current, compact: Bool = false) -> String {
        guard let value else { return "—" }
        let decimals = compact && metric == .averageSpeed ? 0 : metric.decimalPlaces
        return value.formatted(.number.grouping(.never).precision(.fractionLength(0...decimals)).locale(locale))
    }
}

struct ScooterActivityState: Codable, Hashable {
    let leading: ScooterActivityReading
    let trailing: ScooterActivityReading
    let detail: ScooterActivityReading
    let accent: ScooterActivityColor?

    var hasReadings: Bool {
        leading.value != nil || trailing.value != nil || detail.value != nil
    }
}

#if canImport(ActivityKit)
struct ScooterActivityAttributes: ActivityAttributes {
    typealias ContentState = ScooterActivityState
    let sessionID: UUID
}
#endif
