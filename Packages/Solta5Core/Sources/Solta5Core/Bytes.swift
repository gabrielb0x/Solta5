import Foundation

/// Small binary helpers — the Swift equivalent of `mobile/pwa/js/bin.js`
/// (struct.pack/unpack style helpers + zlib-compatible CRC32).
public enum Bytes {
    public static func hex(_ bytes: [UInt8]) -> String {
        var s = ""
        s.reserveCapacity(bytes.count * 2)
        for b in bytes { s += String(format: "%02x", b) }
        return s
    }

    public static func fromHex(_ string: String) -> [UInt8]? {
        let chars = Array(string.lowercased().filter { !$0.isWhitespace })
        guard chars.count % 2 == 0 else { return nil }
        var out = [UInt8]()
        out.reserveCapacity(chars.count / 2)
        var i = 0
        while i < chars.count {
            guard let byte = UInt8(String(chars[i]) + String(chars[i + 1]), radix: 16) else { return nil }
            out.append(byte)
            i += 2
        }
        return out
    }

    public static func u16le(_ n: Int) -> [UInt8] {
        [UInt8(n & 0xff), UInt8((n >> 8) & 0xff)]
    }

    public static func u32le(_ n: UInt32) -> [UInt8] {
        [UInt8(n & 0xff), UInt8((n >> 8) & 0xff), UInt8((n >> 16) & 0xff), UInt8((n >> 24) & 0xff)]
    }

    public static func readU16le(_ b: [UInt8], _ offset: Int) -> Int {
        Int(b[offset]) | (Int(b[offset + 1]) << 8)
    }

    public static func readU32le(_ b: [UInt8], _ offset: Int) -> UInt32 {
        UInt32(b[offset]) | (UInt32(b[offset + 1]) << 8) | (UInt32(b[offset + 2]) << 16) | (UInt32(b[offset + 3]) << 24)
    }
}

private let crcTable: [UInt32] = {
    var table = [UInt32](repeating: 0, count: 256)
    for n in 0..<256 {
        var c = UInt32(n)
        for _ in 0..<8 {
            c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
        }
        table[n] = c
    }
    return table
}()

/// CRC32 (IEEE 802.3, zlib-compatible) — matches Python `zlib.crc32`.
public func crc32(_ bytes: [UInt8]) -> UInt32 {
    updateCRC32(0xFFFFFFFF, with: bytes) ^ 0xFFFFFFFF
}

/// Updates the internal, unfinalized CRC32 state across consecutive chunks.
func updateCRC32(_ checksum: UInt32, with bytes: some Sequence<UInt8>) -> UInt32 {
    var checksum = checksum
    for byte in bytes {
        checksum = crcTable[Int((checksum ^ UInt32(byte)) & 0xff)] ^ (checksum >> 8)
    }
    return checksum
}
