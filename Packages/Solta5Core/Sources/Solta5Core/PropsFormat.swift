import Foundation

public struct RideRecord: Equatable, Codable {
    public let dur: String
    public let dist: String
    public let avg: String
    public let top: String
    /// The numbers behind the strings; distance and speeds are in the scooter's unit.
    public let minutes: Double
    public let distance: Double
    public let avgSpeed: Double
    public let topSpeed: Double
    public let imperial: Bool
}

/// Lifetime battery counters decoded from 4.7 (MORE_BATTERY_INFO).
public struct BatteryInfo: Equatable {
    public let energyKWh: Double
    public let capacityAh: Int
    public let deepDischarges: Int
}

/// 4.8 (MORE_BATTERY_INFO_2): when the battery last hit an extreme temperature.
public struct BatteryExtremes: Equatable {
    public let extremeTemperatureAt: DateComponents?
    public let chargingSeconds: Int
}

/// 3.7 (TIRE_MAINTENANCE): decimal "[state][interval days][remaining days]".
public struct TireMaintenance: Equatable {
    public static let serviceID = 3
    public static let propertyID = 7
    public static let typeCode = 10
    public static let propertyKey = "\(serviceID).\(propertyID)"

    public enum State: Int, Equatable {
        case active = 0
        case due = 1
        case off = 2
    }

    public enum Command: String, Equatable {
        case enable = "0"
        case disable = "2"
        case restart = "3"

        public func payload(intervalDays: Int) -> [UInt8]? {
            guard (1...999).contains(intervalDays) else { return nil }
            return Array((rawValue + String(format: "%03d", intervalDays)).utf8)
        }
    }

    public let state: State
    public let intervalDays: Int
    public let remainingDays: Int?
    public var reminderOn: Bool { state != .off }
}

/// A single property rendered for display (the Swift analogue of the object
/// `formatProperty` returns in `props.js`).
public struct FormattedProperty: Equatable {
    public let key: String
    public let siid: Int
    public let piid: Int
    public let name: String
    public let label: String
    public let type: String
    public let secret: Bool
    public let text: String
    public let num: Double?
    public let rides: [RideRecord]?
    public let groups: [String]
    /// Decoded value as a string, for the structured parsers. Always nil for secrets.
    public let raw: String?

    public init(key: String, siid: Int, piid: Int, name: String, label: String, type: String,
                secret: Bool, text: String, num: Double?, rides: [RideRecord]?, groups: [String],
                raw: String? = nil) {
        self.key = key; self.siid = siid; self.piid = piid; self.name = name; self.label = label
        self.type = type; self.secret = secret; self.text = text; self.num = num; self.rides = rides; self.groups = groups
        self.raw = raw
    }
}

extension Catalog {
    static func isNum(_ d: Spec.Decoded) -> Double? {
        switch d {
        case .int(let n): return Double(n)
        case .double(let x): return x.isFinite ? x : nil
        default: return nil
        }
    }

    static func asString(_ d: Spec.Decoded) -> String {
        switch d {
        case .string(let s): return s
        case .int(let n): return String(n)
        case .double(let x): return numG(x)
        case .none: return ""
        }
    }

    /// Compact numeric string without trailing zeros (rough analogue of Python `{v:g}`).
    static func numG(_ v: Double) -> String {
        if v == v.rounded() && abs(v) < 1e15 { return String(Int64(v)) }
        return String(format: "%g", v)
    }

    static func unitText(name: String, v: Double, unitMult: Double) -> String? {
        guard let (mul, unit) = units[name] else { return nil }
        let base = v * mul
        if unit == "km" && unitMult != 1.0 { return numG(base * unitMult) + " mi" }
        if unit == "km/h" && unitMult != 1.0 { return numG(base * unitMult) + " mph" }
        if mul != 1.0 { return numG(base) + " " + unit }
        return numG(v) + " " + unit
    }

    static func pad2(_ n: Int) -> String { String(format: "%02d", n) }

    static func fmtRidingTime(_ v: Double) -> String {
        guard v >= 0 else { return numG(v) }
        let s = Int(v)
        let h = s / 3600
        let rem = s % 3600
        let m = rem / 60
        let sec = rem % 60
        if h > 0 { return "\(h)h \(pad2(m))m \(pad2(sec))s" }
        if m > 0 { return "\(m)m \(pad2(sec))s" }
        return "\(sec) s"
    }

    public static func tireMaintenance(_ raw: String?) -> TireMaintenance? {
        let s = (raw ?? "").trimmingCharacters(in: .whitespaces)
        let digits = Array(s.utf8)
        guard (7...9).contains(digits.count), digits.allSatisfy({ (48...57).contains($0) }),
              let state = TireMaintenance.State(rawValue: Int(digits[0]) - 48),
              let interval = Int(String(decoding: digits[1..<4], as: UTF8.self)),
              let remaining = UInt16(String(decoding: digits[4...], as: UTF8.self)) else { return nil }
        // The firmware prints an unsigned subtraction. Due and disabled states take precedence,
        // and a value above the interval cannot be a valid countdown.
        let remainingDays = state == .active && interval > 0 && Int(remaining) <= interval ? Int(remaining) : nil
        return TireMaintenance(state: state, intervalDays: interval, remainingDays: remainingDays)
    }

    public static func batteryInfo(_ raw: String?) -> BatteryInfo? {
        let s = (raw ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        guard s.count >= 14, s.allSatisfy({ $0.isHexDigit }) else { return nil }
        let a = Array(s)
        func h(_ r: Range<Int>) -> Int { Int(String(a[r]), radix: 16) ?? 0 }
        return BatteryInfo(energyKWh: Double(h(0..<6)) / 1000.0, capacityAh: h(6..<10), deepDischarges: h(10..<14))
    }

    public static func batteryExtremes(_ raw: String?) -> BatteryExtremes? {
        let s = (raw ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        guard s.count >= 16, s.allSatisfy({ $0.isHexDigit }) else { return nil }
        let a = Array(s)
        func h(_ r: Range<Int>) -> Int { Int(String(a[r]), radix: 16) ?? 0 }
        let y = h(0..<2), mo = h(2..<4), d = h(4..<6)
        let at: DateComponents? = (y == 0 && mo == 0 && d == 0) ? nil
            : DateComponents(year: 2000 + y, month: mo, day: d, hour: h(6..<8), minute: h(8..<10), second: h(10..<12))
        return BatteryExtremes(extremeTemperatureAt: at, chargingSeconds: h(12..<16))
    }

    static func fmtTire(_ raw: String) -> String {
        guard let t = tireMaintenance(raw) else {
            let s = raw.trimmingCharacters(in: .whitespaces)
            return s.isEmpty ? "empty" : s
        }
        switch t.state {
        case .off:
            return "reminder off, interval \(t.intervalDays) days"
        case .due:
            return "inspection due, interval \(t.intervalDays) days"
        case .active:
            let interval = "reminder on, interval \(t.intervalDays) days"
            return t.remainingDays.map { "\(interval), remaining \($0) days" } ?? interval
        }
    }

    static func fmtMoreBattery(_ raw: String) -> String {
        guard let b = batteryInfo(raw) else {
            let s = raw.trimmingCharacters(in: .whitespaces).lowercased()
            return s.isEmpty ? "empty" : s
        }
        return "output \(String(format: "%.2f", b.energyKWh)) kWh, capacity \(b.capacityAh) Ah, deep discharges \(b.deepDischarges)"
    }

    static func fmtMoreBattery2(_ raw: String) -> String {
        guard let e = batteryExtremes(raw) else {
            let s = raw.trimmingCharacters(in: .whitespaces).lowercased()
            return s.isEmpty ? "empty" : s
        }
        guard let at = e.extremeTemperatureAt else { return "extreme temp: no data, charging \(e.chargingSeconds) s" }
        let date = "\(String(format: "%04d", at.year ?? 0))-\(pad2(at.month ?? 0))-\(pad2(at.day ?? 0))"
        let time = "\(pad2(at.hour ?? 0)):\(pad2(at.minute ?? 0)):\(pad2(at.second ?? 0))"
        return "extreme temp: \(date) \(time), charging \(e.chargingSeconds) s"
    }

    public static func rideRecords(_ raw: String, unitMult: Double) -> [RideRecord] {
        let s = Array(raw.trimmingCharacters(in: .whitespaces))
        var out = [RideRecord]()
        var i = 0
        while i + 16 <= s.count {
            let chunk = Array(s[i..<i + 16])
            func n(_ r: Range<Int>) -> Double { Double(Int(String(chunk[r])) ?? 0) }
            let dur = n(0..<4) / 10.0
            let dist = n(4..<8) / 10.0 * unitMult
            let avg = n(8..<12) / 10.0 * unitMult
            let top = n(12..<16) / 10.0 * unitMult
            i += 16
            if dur == 0 && dist == 0 && avg == 0 && top == 0 { continue }
            let dunit = unitMult != 1.0 ? "mi" : "km"
            let sunit = unitMult != 1.0 ? "mph" : "km/h"
            let dtxt: String
            if dur >= 60 {
                let r = Int(dur.rounded())
                dtxt = "\(r / 60)h \(pad2(r % 60))m"
            } else {
                dtxt = "\(Int(dur)) min"
            }
            out.append(RideRecord(dur: dtxt,
                                  dist: String(format: "%.1f %@", dist, dunit),
                                  avg: String(format: "%.1f %@", avg, sunit),
                                  top: String(format: "%.1f %@", top, sunit),
                                  minutes: dur, distance: dist, avgSpeed: avg, topSpeed: top,
                                  imperial: unitMult != 1.0))
        }
        return out
    }

    /// BLE 2.7.0_0015 publishes batSoc as UINT16, already in mAh, in steps of ten.
    static func remainingCapacityMah(tcode: Int?, bytes: [UInt8]) -> Int? {
        guard tcode == 3, bytes.count == 2 else { return nil }
        let capacity = Bytes.readU16le(bytes, 0)
        return capacity.isMultiple(of: 10) ? capacity : nil
    }

    /// Safe, human-readable rendering of one property (secrets masked).
    public static func format(siid: Int, piid: Int, tcode: Int?, value: [UInt8], unitMult: Double = 1.0) -> FormattedProperty {
        let key = "\(siid).\(piid)"
        let name = names[key] ?? "?"
        let label = labels[key] ?? name
        let typeStr = tcode.flatMap { types[$0] } ?? (tcode.map { "type\($0)" } ?? "?")
        let groups = propGroups[key] ?? []

        if sensitive.contains(key) {
            return FormattedProperty(key: key, siid: siid, piid: piid, name: name, label: label,
                                     type: typeStr, secret: true,
                                     text: value.isEmpty ? "hidden" : "hidden (\(value.count) bytes)",
                                     num: nil, rides: nil, groups: groups)
        }
        if value.isEmpty {
            return FormattedProperty(key: key, siid: siid, piid: piid, name: name, label: label,
                                     type: typeStr, secret: false, text: "empty", num: nil, rides: nil, groups: groups)
        }

        let decoded = Spec.decodeValue(tcode: tcode, value)
        if key == "1.2" {
            // 5 Pro reports UINT8. Some fixtures and compatible devices use UINT16.
            let isUnsigned = (tcode == 1 && value.count == 1) || (tcode == 3 && value.count == 2)
            guard isUnsigned, case .int(let percent) = decoded, (0...100).contains(percent) else {
                return FormattedProperty(key: key, siid: siid, piid: piid, name: name, label: label,
                                         type: typeStr, secret: false, text: "unavailable", num: nil, rides: nil,
                                         groups: groups, raw: asString(decoded))
            }
        }
        if key == "1.3", remainingCapacityMah(tcode: tcode, bytes: value) == nil {
            return FormattedProperty(key: key, siid: siid, piid: piid, name: name, label: label,
                                     type: typeStr, secret: false, text: "unavailable", num: nil,
                                     rides: nil, groups: groups, raw: asString(decoded))
        }
        if key == TireMaintenance.propertyKey, tcode != TireMaintenance.typeCode {
            return FormattedProperty(key: key, siid: siid, piid: piid, name: name, label: label,
                                     type: typeStr, secret: false, text: "unavailable", num: nil,
                                     rides: nil, groups: groups)
        }
        var num: Double?
        if let v = isNum(decoded) {
            if let (mul, unit) = units[name] {
                num = v * mul * ((unit == "km" || unit == "km/h") ? unitMult : 1.0)
            } else {
                num = v
            }
        }

        var text: String
        var rides: [RideRecord]?
        if key == TireMaintenance.propertyKey {
            text = fmtTire(asString(decoded))
        } else if key == "4.7" {
            text = fmtMoreBattery(asString(decoded))
        } else if key == "4.8" {
            text = fmtMoreBattery2(asString(decoded))
        } else if siid == 6 && piid >= 1 && piid <= 5 {
            let recs = rideRecords(asString(decoded), unitMult: unitMult)
            rides = recs
            text = recs.isEmpty ? "empty" : "\(recs.count) ride(s)"
        } else if key == "2.8", let v = isNum(decoded) {
            text = fmtRidingTime(v)
        } else if let table = enumLabels[key], let v = isNum(decoded) {
            if let lbl = table[Int(v)] { text = "\(lbl) (raw \(Int(v)))" } else { text = numG(v) }
        } else if boolProps.contains(key), let v = isNum(decoded) {
            text = v != 0 ? "on" : "off"
        } else if let v = isNum(decoded) {
            text = unitText(name: name, v: v, unitMult: unitMult) ?? numG(v)
        } else {
            text = asString(decoded)
        }

        return FormattedProperty(key: key, siid: siid, piid: piid, name: name, label: label,
                                 type: typeStr, secret: false, text: text, num: num, rides: rides, groups: groups,
                                 raw: asString(decoded))
    }
}
