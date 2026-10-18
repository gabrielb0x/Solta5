import Foundation

/// MiBeacon frame from the FE95 service data a Xiaomi device advertises. The
/// Scooter 5 Pro sends 11 bytes — `fctrl(2) product_id(2) frame_cnt(1) mac(6)`, no
/// objects, no encryption (see docs/BLE.md §8) — which is enough to recognise *your*
/// scooter by its MAC even though CoreBluetooth hides the real address.
public struct MiBeacon: Equatable {
    public static let scooter5ProProductId: UInt16 = 0x50d3

    public let frameControl: UInt16
    public let productId: UInt16
    public let frameCounter: UInt8
    /// "2C:19:5C:DE:DE:88" when the frame carries the MAC (frame-control bit 4).
    public let mac: String?

    public init?(serviceData d: [UInt8]) {
        guard d.count >= 5 else { return nil }
        frameControl = UInt16(d[0]) | (UInt16(d[1]) << 8)
        productId = UInt16(d[2]) | (UInt16(d[3]) << 8)
        frameCounter = d[4]
        if frameControl & 0x10 != 0, d.count >= 11 {
            mac = d[5..<11].reversed().map { String(format: "%02X", $0) }.joined(separator: ":")
        } else {
            mac = nil
        }
    }

    public var isScooter5Pro: Bool { productId == MiBeacon.scooter5ProProductId }

    /// "2c195cdede88" / "2c-19-5c-de-de-88" / "2C:19:5C:DE:DE:88" → "2C:19:5C:DE:DE:88".
    public static func normalizeMac(_ s: String) -> String? {
        let hex = s.uppercased().filter { $0.isHexDigit }
        guard hex.count == 12 else { return nil }
        var parts = [String]()
        var i = hex.startIndex
        while i < hex.endIndex {
            let j = hex.index(i, offsetBy: 2)
            parts.append(String(hex[i..<j]))
            i = j
        }
        return parts.joined(separator: ":")
    }
}
