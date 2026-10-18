import Foundation

/// RC4 stream cipher. Xiaomi's cloud API encrypts request params with RC4 after
/// discarding the first 1024 keystream bytes (RC4-drop1024) — see
/// `tools/xct/token_extractor.py` `encrypt_rc4` / `decrypt_rc4`.
public func rc4(key: [UInt8], _ data: [UInt8], drop: Int = 0) -> [UInt8] {
    guard !key.isEmpty else { return data }
    var s = (0...255).map { UInt8($0) }
    var j = 0
    for i in 0..<256 {
        j = (j + Int(s[i]) + Int(key[i % key.count])) & 0xff
        s.swapAt(i, j)
    }
    var i = 0
    j = 0
    // Drop the first `drop` keystream bytes (Xiaomi uses 1024).
    for _ in 0..<drop {
        i = (i + 1) & 0xff
        j = (j + Int(s[i])) & 0xff
        s.swapAt(i, j)
    }
    var out = [UInt8]()
    out.reserveCapacity(data.count)
    for byte in data {
        i = (i + 1) & 0xff
        j = (j + Int(s[i])) & 0xff
        s.swapAt(i, j)
        let k = s[(Int(s[i]) + Int(s[j])) & 0xff]
        out.append(byte ^ k)
    }
    return out
}
