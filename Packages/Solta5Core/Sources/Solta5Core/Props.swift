import Foundation

/// Scooter 5 Pro property catalog + human formatting — English port of
/// `mobile/pwa/js/props.js` / `webui/props.py`. Property keys are "siid.piid".
public enum Catalog {
    public static let types: [Int: String] = [
        0: "BOOL", 1: "UINT8", 2: "INT8", 3: "UINT16", 4: "INT16",
        5: "UINT32", 6: "INT32", 7: "UINT64", 8: "INT64", 9: "FLOAT", 10: "STRING",
    ]

    public static let names: [String: String] = [
        "1.1": "RIDING_MODE", "1.2": "BATTERY_LEVEL", "1.3": "REMAINING_BATTERY",
        "1.4": "VOLTAGE", "1.5": "CURRENT", "1.6": "POWER",
        "1.7": "REMAINING_MILEAGE", "1.8": "FAULT", "1.9": "CURRENT_MILEAGE",
        "2.1": "AVERAGE_SPEED", "2.2": "IS_LOCKED", "2.3": "CRUISE_IS_ON",
        "2.4": "TAIL_LIGHT_IS_ON", "2.5": "ENERGY_RECOVERY", "2.6": "TOTAL_MILEAGE",
        "2.7": "IS_RIDING", "2.8": "RIDING_TIME", "2.9": "HIGHEST_SPEED",
        "2.10": "ASR_IS_ON", "2.11": "REMAINING_MILEAGE_ALGORITHM",
        "2.12": "AUTO_LIGHT", "2.13": "TCS", "2.14": "INTELLIGENT_DOWNHILL",
        "2.15": "HILL_PARKING", "2.16": "ATMOSPHERE_LIGHT",
        "2.17": "BLUETOOTH_SEARCH_ON", "2.18": "FAKE_SHUTDOWN_STATUS",
        "3.1": "BATTERY_STATUS", "3.2": "BATTERY_TEMPERATURE",
        "3.3": "SCOOTER_TEMPERATURE", "3.4": "LOCK_WARNING", "3.5": "MILEAGE_UNIT",
        "3.6": "OOB_CODE", "3.7": "TIRE_MAINTENANCE", "3.8": "ACTIVATION_DATE",
        "3.9": "RIDING_RECORDS", "3.10": "IS_CHARGING",
        "3.11": "NUMBER_OF_CYCLES", "3.12": "SOH",
        "4.1": "PRODUCTION_DATE", "4.2": "BATTERY_SN", "4.3": "BMS_FIRMWARE_VERSION",
        "4.4": "SCOOTER_SN", "4.5": "FIRMWARE_VERSION",
        "4.6": "RESTORE_SCOOTER_SETTINGS", "4.7": "MORE_BATTERY_INFO",
        "4.8": "MORE_BATTERY_INFO_2", "4.10": "BLUETOOTH_CAR_SEARCH",
        "6.1": "LOG_1", "6.2": "LOG_2", "6.3": "LOG_3", "6.4": "LOG_4", "6.5": "LOG_5",
    ]

    public static let labels: [String: String] = [
        "1.1": "Mode", "1.2": "Battery", "1.3": "Remaining capacity",
        "1.4": "Voltage", "1.5": "Current", "1.6": "Power",
        "1.7": "Range", "1.8": "Fault", "1.9": "Trip (session)",
        "2.1": "Average speed", "2.2": "Lock", "2.3": "Cruise",
        "2.4": "Tail light", "2.5": "Energy recovery", "2.6": "Total mileage",
        "2.7": "Moving", "2.8": "Ride time", "2.9": "Max speed",
        "2.10": "ASR", "2.11": "Range algorithm", "2.12": "Auto light",
        "2.13": "TCS", "2.14": "Smart downhill", "2.15": "Hill parking",
        "2.16": "Ambient light", "2.17": "BT search", "2.18": "Fake shutdown",
        "3.1": "Battery status", "3.2": "Battery temp.", "3.3": "Scooter temp.",
        "3.4": "Lock alarm", "3.5": "Units", "3.6": "OOB",
        "3.7": "Tire service", "3.8": "Activation", "3.9": "Ride records",
        "3.10": "Charging", "3.11": "Charge cycles", "3.12": "Battery health",
        "4.1": "Production date", "4.2": "Battery SN", "4.3": "BMS firmware",
        "4.4": "Scooter SN", "4.5": "Firmware", "4.6": "Reset settings",
        "4.7": "Battery (detailed)", "4.8": "Battery (extreme)", "4.10": "Scooter finder",
        "6.1": "Log 1", "6.2": "Log 2", "6.3": "Log 3", "6.4": "Log 4", "6.5": "Log 5",
    ]

    /// name -> (multiplier, unit). "km"/"km/h" trigger imperial conversion when the
    /// scooter reports miles.
    public static let units: [String: (Double, String)] = [
        // The 5 Pro BLE 0015 cache exports all three electrical fields in hundredths.
        "VOLTAGE": (0.01, "V"), "CURRENT": (0.01, "A"), "POWER": (0.01, "W"),
        "TOTAL_MILEAGE": (0.01, "km"), "CURRENT_MILEAGE": (0.01, "km"),
        "REMAINING_MILEAGE": (0.01, "km"),
        "BATTERY_LEVEL": (1.0, "%"), "REMAINING_BATTERY": (1.0, "mAh"), "SOH": (1.0, "%"),
        "AVERAGE_SPEED": (0.01, "km/h"), "HIGHEST_SPEED": (0.01, "km/h"),
        "BATTERY_TEMPERATURE": (1.0, "°C"), "SCOOTER_TEMPERATURE": (1.0, "°C"),
        "RIDING_TIME": (1.0, "s"),
    ]

    public static let sensitive: Set<String> = ["3.6", "4.2", "4.4"]
    public static let dangerousExcluded: Set<String> = ["4.6"]

    public struct Writable { public let type: Int; public let confirm: String?; public let values: [Int]? }

    public static let writable: [String: Writable] = [
        // Speed mode P/D/S plus the reserved X (4), all confirmed accepted on-device.
        "1.1": Writable(type: 1, confirm: nil, values: RidingMode.allCases.map { $0.rawValue }),
        "2.2": Writable(type: 0, confirm: "Lock / unlock the scooter?", values: nil),
        "2.3": Writable(type: 0, confirm: nil, values: nil),
        "2.4": Writable(type: 0, confirm: nil, values: nil),
        "2.12": Writable(type: 0, confirm: nil, values: nil),
        "2.13": Writable(type: 0, confirm: nil, values: nil),
        "2.14": Writable(type: 0, confirm: nil, values: nil),
        "2.15": Writable(type: 0, confirm: nil, values: nil),
        "2.17": Writable(type: 0, confirm: nil, values: nil),
        "2.5": Writable(type: 1, confirm: nil, values: [30, 60, 90]),
        "2.16": Writable(type: 1, confirm: nil, values: [0, 1, 2]),
        "3.5": Writable(type: 1, confirm: nil, values: [1, 0]),
    ]

    public static func isWritable(_ key: String) -> Bool {
        writable[key] != nil && !dangerousExcluded.contains(key) && !sensitive.contains(key)
    }

    public static let boolProps: Set<String> = [
        "2.2", "2.3", "2.4", "2.10", "2.12", "2.13", "2.14", "2.15", "2.17", "2.18", "3.10", "4.10",
    ]

    public static let faultLabels: [Int: String] = [
        0: "normal", 10: "dashboard comm error", 11: "controller overload",
        12: "controller error", 14: "throttle cable error", 15: "brake lever cable error",
        18: "motor error", 21: "battery comm error", 24: "battery overpressure",
        28: "controller error", 29: "controller error", 39: "battery error",
        40: "controller error", 45: "controller overheat", 50: "battery temperature fault",
        52: "battery error",
    ]

    public static let enumLabels: [String: [Int: String]] = [
        "1.1": [11: "P — walk", 2: "D — standard", 3: "S — sport", 4: "X — performance"],
        "1.8": faultLabels,
        "2.5": [30: "weak", 60: "middle", 90: "strong"],
        "2.7": [0: "not moving", 1: "transition", 2: "moving"],
        "2.16": [0: "off", 1: "on", 2: "active"],
        "3.1": [1: "OK"],
        "3.5": [1: "KM", 0: "MI"],
    ]

    public static let logSet: [(Int, Int)] = [(6, 1), (6, 2), (6, 3), (6, 4), (6, 5)]

    /// Polled every cycle. Cruise (2.3) and lock (2.2) are here because the app
    /// exposes them as first-class controls and must show their real state.
    public static let dynamicSet: [(Int, Int)] = [
        (3, 5),
        (1, 1), (2, 7), (2, 9), (2, 1), (1, 9), (2, 8),
        (1, 2), (3, 10), (1, 4), (1, 5), (1, 6), (3, 2), (1, 8),
        (2, 3), (2, 2),
    ]

    public static let staticSet: [(Int, Int)] = [
        (1, 3), (1, 7), (2, 4), (2, 5), (2, 6),
        (2, 10), (2, 11), (2, 12), (2, 13), (2, 14), (2, 15), (2, 16), (2, 17), (2, 18),
        (3, 1), (3, 3), (3, 4), (3, 7), (3, 8), (3, 11), (3, 12),
        (4, 1), (4, 3), (4, 5), (4, 7), (4, 8), (4, 10),
    ]

    public struct Group { public let id: String; public let title: String; public let props: [(Int, Int)] }

    public static let groups: [Group] = [
        Group(id: "ride", title: "Riding", props: [(1, 1), (2, 7), (2, 9), (2, 1), (2, 8), (1, 9), (1, 7), (2, 6)]),
        Group(id: "battery", title: "Battery & electrical", props: [(1, 2), (1, 3), (1, 4), (1, 5), (1, 6), (1, 8), (3, 1), (3, 2), (3, 10), (3, 11), (3, 12)]),
        Group(id: "functions", title: "Functions & settings", props: [(2, 2), (2, 3), (2, 4), (2, 5), (2, 10), (2, 12), (2, 13), (2, 14), (2, 15), (2, 16), (2, 17), (2, 18), (3, 4), (3, 5), (4, 10)]),
        Group(id: "identity", title: "Device", props: [(4, 5), (4, 3), (4, 1), (3, 8), (3, 3), (4, 7), (4, 8)]),
        Group(id: "logs", title: "Ride log", props: logSet),
    ]

    public static let propGroups: [String: [String]] = {
        var map = [String: [String]]()
        for g in groups {
            for (s, p) in g.props { map["\(s).\(p)", default: []].append(g.id) }
        }
        return map
    }()

    public static var fullSafeSet: [(Int, Int)] {
        var seen = Set<String>()
        var out = [(Int, Int)]()
        for (s, p) in dynamicSet + staticSet + logSet {
            let k = "\(s).\(p)"
            if !seen.contains(k) { seen.insert(k); out.append((s, p)) }
        }
        return out
    }

    public static func unitMultiplier(_ mileageUnitValue: Double?) -> Double {
        guard let v = mileageUnitValue else { return 1.0 }
        return v != 1 ? 0.6213712 : 1.0
    }

    /// Little-endian bytes of an integer SET value for spec type `tcode`.
    /// Nil for FLOAT / STRING / unknown types — the app never writes those.
    public static func encode(_ value: Int, tcode: Int) -> [UInt8]? {
        let size: Int
        switch tcode {
        case 0: return [value != 0 ? 1 : 0]
        case 1, 2: size = 1
        case 3, 4: size = 2
        case 5, 6: size = 4
        case 7, 8: size = 8
        default: return nil
        }
        var bits = UInt64(bitPattern: Int64(value))
        var out = [UInt8]()
        for _ in 0..<size {
            out.append(UInt8(bits & 0xff))
            bits >>= 8
        }
        return out
    }
}

/// Speed modes of property 1.1. "X" (4) is the reserved mode Xiaomi never shipped;
/// it was confirmed on-device to be accepted and to cap the scooter at ~10 km/h, so
/// the app now offers it as a selectable (limited) mode.
public enum RidingMode: Int, CaseIterable, Identifiable {
    case walk = 11
    case standard = 2
    case sport = 3
    case limited = 4

    public var id: Int { rawValue }

    public var letter: String {
        switch self {
        case .walk: return "P"
        case .standard: return "D"
        case .sport: return "S"
        case .limited: return "X"
        }
    }

    public var title: String {
        switch self {
        case .walk: return "Walk"
        case .standard: return "Standard"
        case .sport: return "Sport"
        case .limited: return "Limited"
        }
    }

    /// Letter for any raw value the scooter reports.
    public static func letter(raw: Int) -> String? {
        RidingMode(rawValue: raw)?.letter
    }
}
