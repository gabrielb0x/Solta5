import Foundation

public enum RideTelemetryValue: Codable, Equatable, Sendable {
    case boolean(Bool)
    case integer(Int64)
    case unsigned(UInt64)
    case decimal(Double)
    case text(String)

    fileprivate var number: Double? {
        switch self {
        case .boolean(let value): return value ? 1 : 0
        case .integer(let value): return Double(value)
        case .unsigned(let value): return Double(value)
        case .decimal(let value): return value
        case .text: return nil
        }
    }
}

public struct RideTelemetryDerived: Codable, Equatable, Sendable {
    public let batteryWatts: Double?
    public let powerDirectionKnown: Bool?
    public let averageSpeedKph: Double?
    public let estimatedHeatLossWatts: Double?
    public let estimatedTemperatureRiseCelsius: Double?

    public init(batteryWatts: Double? = nil, powerDirectionKnown: Bool? = nil, averageSpeedKph: Double? = nil,
                estimatedHeatLossWatts: Double? = nil, estimatedTemperatureRiseCelsius: Double? = nil) {
        self.batteryWatts = batteryWatts.flatMap { $0.isFinite ? $0 : nil }
        self.powerDirectionKnown = self.batteryWatts == nil ? nil : powerDirectionKnown
        self.averageSpeedKph = Self.nonnegative(averageSpeedKph)
        self.estimatedHeatLossWatts = Self.nonnegative(estimatedHeatLossWatts)
        self.estimatedTemperatureRiseCelsius = Self.nonnegative(estimatedTemperatureRiseCelsius)
    }

    private static func nonnegative(_ value: Double?) -> Double? {
        value.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
    }
}

public struct RideTelemetrySample: Codable, Equatable, Sendable {
    public let recordedAt: Date
    public let siid: Int
    public let piid: Int
    public let typeCode: Int
    public let value: RideTelemetryValue
    /// Scaled number in metric units. The native typed value remains available separately.
    public let normalizedNumber: Double?
    public let unit: String?
    public let derived: RideTelemetryDerived?

    public var propertyKey: String { "\(siid).\(piid)" }
    public var propertyName: String? { Catalog.names[propertyKey] }

    public init?(property: Spec.ParsedObject, at recordedAt: Date = Date(), derived: RideTelemetryDerived? = nil) {
        let key = "\(property.siid).\(property.piid)"
        guard recordedAt.timeIntervalSinceReferenceDate.isFinite,
              property.status == 0, let name = Catalog.names[key], !Catalog.sensitive.contains(key),
              let code = property.tcode, let bytes = property.value,
              let value = Self.decode(code: code, bytes: bytes) else { return nil }
        if key == "1.2" {
            guard code == 1 || code == 3, let percent = value.number, (0...100).contains(percent) else { return nil }
        }
        if key == "1.3", Catalog.remainingCapacityMah(tcode: code, bytes: bytes) == nil { return nil }
        let scale = Catalog.units[name]
        self.recordedAt = recordedAt
        self.siid = property.siid
        self.piid = property.piid
        self.typeCode = code
        self.value = value
        self.normalizedNumber = value.number.map { $0 * (scale?.0 ?? 1) }
        self.unit = scale?.1
        self.derived = derived
    }

    var canArchive: Bool {
        recordedAt.timeIntervalSinceReferenceDate.isFinite &&
            Catalog.names[propertyKey] != nil && !Catalog.sensitive.contains(propertyKey)
    }

    private static let widths = [1, 1, 1, 2, 2, 4, 4, 8, 8, 4]

    private static func decode(code: Int, bytes: [UInt8]) -> RideTelemetryValue? {
        if code == 10 {
            guard !bytes.isEmpty, let text = String(bytes: bytes, encoding: .utf8) else { return nil }
            return .text(text)
        }
        guard widths.indices.contains(code), bytes.count == widths[code] else { return nil }
        switch Spec.decodeValue(tcode: code, bytes) {
        case .int(let number):
            switch code {
            case 0: return .boolean(number != 0)
            case 1, 3, 5, 7: return .unsigned(UInt64(bitPattern: number))
            default: return .integer(number)
            }
        case .double(let number) where number.isFinite:
            return .decimal(number)
        default:
            return nil
        }
    }
}

public struct RideArchiveSummary: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let startedAt: Date
    public let endedAt: Date?
    public let sampleCount: Int
    public let isInterrupted: Bool
}
