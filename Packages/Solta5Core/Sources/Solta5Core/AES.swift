import Foundation

/// Minimal, self-contained AES-128 (block + CBC-no-pad decrypt). Pure Swift so the
/// core builds identically on Linux and Apple. swift-crypto only exposes AES-GCM/KeyWrap,
/// but the scooter login needs AES-CCM (built from the raw block in `CCM.swift`) and the
/// Mi-cloud LTMK path needs AES-128-CBC decrypt — hence this. Correctness over speed;
/// all payloads here are a few dozen bytes. Validated against the FIPS-197 test vector.
public struct AES128 {
    private var roundKeys: [UInt8] // 176 bytes (11 round keys)

    public init(key: [UInt8]) {
        precondition(key.count == 16, "AES128 requires a 16-byte key")
        roundKeys = AES128.expandKey(key)
    }

    // MARK: - S-boxes

    private static let sbox: [UInt8] = [
        0x63,0x7c,0x77,0x7b,0xf2,0x6b,0x6f,0xc5,0x30,0x01,0x67,0x2b,0xfe,0xd7,0xab,0x76,
        0xca,0x82,0xc9,0x7d,0xfa,0x59,0x47,0xf0,0xad,0xd4,0xa2,0xaf,0x9c,0xa4,0x72,0xc0,
        0xb7,0xfd,0x93,0x26,0x36,0x3f,0xf7,0xcc,0x34,0xa5,0xe5,0xf1,0x71,0xd8,0x31,0x15,
        0x04,0xc7,0x23,0xc3,0x18,0x96,0x05,0x9a,0x07,0x12,0x80,0xe2,0xeb,0x27,0xb2,0x75,
        0x09,0x83,0x2c,0x1a,0x1b,0x6e,0x5a,0xa0,0x52,0x3b,0xd6,0xb3,0x29,0xe3,0x2f,0x84,
        0x53,0xd1,0x00,0xed,0x20,0xfc,0xb1,0x5b,0x6a,0xcb,0xbe,0x39,0x4a,0x4c,0x58,0xcf,
        0xd0,0xef,0xaa,0xfb,0x43,0x4d,0x33,0x85,0x45,0xf9,0x02,0x7f,0x50,0x3c,0x9f,0xa8,
        0x51,0xa3,0x40,0x8f,0x92,0x9d,0x38,0xf5,0xbc,0xb6,0xda,0x21,0x10,0xff,0xf3,0xd2,
        0xcd,0x0c,0x13,0xec,0x5f,0x97,0x44,0x17,0xc4,0xa7,0x7e,0x3d,0x64,0x5d,0x19,0x73,
        0x60,0x81,0x4f,0xdc,0x22,0x2a,0x90,0x88,0x46,0xee,0xb8,0x14,0xde,0x5e,0x0b,0xdb,
        0xe0,0x32,0x3a,0x0a,0x49,0x06,0x24,0x5c,0xc2,0xd3,0xac,0x62,0x91,0x95,0xe4,0x79,
        0xe7,0xc8,0x37,0x6d,0x8d,0xd5,0x4e,0xa9,0x6c,0x56,0xf4,0xea,0x65,0x7a,0xae,0x08,
        0xba,0x78,0x25,0x2e,0x1c,0xa6,0xb4,0xc6,0xe8,0xdd,0x74,0x1f,0x4b,0xbd,0x8b,0x8a,
        0x70,0x3e,0xb5,0x66,0x48,0x03,0xf6,0x0e,0x61,0x35,0x57,0xb9,0x86,0xc1,0x1d,0x9e,
        0xe1,0xf8,0x98,0x11,0x69,0xd9,0x8e,0x94,0x9b,0x1e,0x87,0xe9,0xce,0x55,0x28,0xdf,
        0x8c,0xa1,0x89,0x0d,0xbf,0xe6,0x42,0x68,0x41,0x99,0x2d,0x0f,0xb0,0x54,0xbb,0x16,
    ]

    private static let invSbox: [UInt8] = {
        var inv = [UInt8](repeating: 0, count: 256)
        for i in 0..<256 { inv[Int(sbox[i])] = UInt8(i) }
        return inv
    }()

    private static let rcon: [UInt8] = [0x01,0x02,0x04,0x08,0x10,0x20,0x40,0x80,0x1b,0x36]

    // MARK: - Key schedule

    private static func expandKey(_ key: [UInt8]) -> [UInt8] {
        var rk = [UInt8](repeating: 0, count: 176)
        for i in 0..<16 { rk[i] = key[i] }
        var bytesGenerated = 16
        var rconIter = 0
        var temp = [UInt8](repeating: 0, count: 4)
        while bytesGenerated < 176 {
            for i in 0..<4 { temp[i] = rk[bytesGenerated - 4 + i] }
            if bytesGenerated % 16 == 0 {
                // rotate
                let t = temp[0]; temp[0] = temp[1]; temp[1] = temp[2]; temp[2] = temp[3]; temp[3] = t
                for i in 0..<4 { temp[i] = sbox[Int(temp[i])] }
                temp[0] ^= rcon[rconIter]
                rconIter += 1
            }
            for i in 0..<4 {
                rk[bytesGenerated] = rk[bytesGenerated - 16] ^ temp[i]
                bytesGenerated += 1
            }
        }
        return rk
    }

    // MARK: - GF(2^8) helpers

    private static func xtime(_ x: UInt8) -> UInt8 {
        (x << 1) ^ (((x >> 7) & 1) == 1 ? 0x1b : 0x00)
    }

    private static func mul(_ a: UInt8, _ b: UInt8) -> UInt8 {
        var a = a
        var b = b
        var p: UInt8 = 0
        for _ in 0..<8 {
            if (b & 1) != 0 { p ^= a }
            let hi = a & 0x80
            a <<= 1
            if hi != 0 { a ^= 0x1b }
            b >>= 1
        }
        return p
    }

    // MARK: - Block encrypt / decrypt (16-byte in/out)

    public func encryptBlock(_ input: [UInt8]) -> [UInt8] {
        var s = input
        addRoundKey(&s, 0)
        for round in 1..<10 {
            subBytes(&s)
            shiftRows(&s)
            mixColumns(&s)
            addRoundKey(&s, round)
        }
        subBytes(&s)
        shiftRows(&s)
        addRoundKey(&s, 10)
        return s
    }

    public func decryptBlock(_ input: [UInt8]) -> [UInt8] {
        var s = input
        addRoundKey(&s, 10)
        var round = 9
        while round >= 1 {
            invShiftRows(&s)
            invSubBytes(&s)
            addRoundKey(&s, round)
            invMixColumns(&s)
            round -= 1
        }
        invShiftRows(&s)
        invSubBytes(&s)
        addRoundKey(&s, 0)
        return s
    }

    private func addRoundKey(_ s: inout [UInt8], _ round: Int) {
        let base = round * 16
        for i in 0..<16 { s[i] ^= roundKeys[base + i] }
    }

    private func subBytes(_ s: inout [UInt8]) { for i in 0..<16 { s[i] = AES128.sbox[Int(s[i])] } }
    private func invSubBytes(_ s: inout [UInt8]) { for i in 0..<16 { s[i] = AES128.invSbox[Int(s[i])] } }

    private func shiftRows(_ s: inout [UInt8]) {
        // state is column-major: index = row + 4*col
        var t = s
        for row in 1..<4 {
            for col in 0..<4 {
                t[row + 4 * col] = s[row + 4 * ((col + row) % 4)]
            }
        }
        s = t
    }

    private func invShiftRows(_ s: inout [UInt8]) {
        var t = s
        for row in 1..<4 {
            for col in 0..<4 {
                t[row + 4 * col] = s[row + 4 * ((col - row + 4) % 4)]
            }
        }
        s = t
    }

    private func mixColumns(_ s: inout [UInt8]) {
        for col in 0..<4 {
            let i = col * 4
            let a0 = s[i], a1 = s[i + 1], a2 = s[i + 2], a3 = s[i + 3]
            s[i]     = AES128.xtime(a0) ^ (AES128.xtime(a1) ^ a1) ^ a2 ^ a3
            s[i + 1] = a0 ^ AES128.xtime(a1) ^ (AES128.xtime(a2) ^ a2) ^ a3
            s[i + 2] = a0 ^ a1 ^ AES128.xtime(a2) ^ (AES128.xtime(a3) ^ a3)
            s[i + 3] = (AES128.xtime(a0) ^ a0) ^ a1 ^ a2 ^ AES128.xtime(a3)
        }
    }

    private func invMixColumns(_ s: inout [UInt8]) {
        for col in 0..<4 {
            let i = col * 4
            let a0 = s[i], a1 = s[i + 1], a2 = s[i + 2], a3 = s[i + 3]
            s[i]     = AES128.mul(a0, 14) ^ AES128.mul(a1, 11) ^ AES128.mul(a2, 13) ^ AES128.mul(a3, 9)
            s[i + 1] = AES128.mul(a0, 9) ^ AES128.mul(a1, 14) ^ AES128.mul(a2, 11) ^ AES128.mul(a3, 13)
            s[i + 2] = AES128.mul(a0, 13) ^ AES128.mul(a1, 9) ^ AES128.mul(a2, 14) ^ AES128.mul(a3, 11)
            s[i + 3] = AES128.mul(a0, 11) ^ AES128.mul(a1, 13) ^ AES128.mul(a2, 9) ^ AES128.mul(a3, 14)
        }
    }

    // MARK: - CBC decrypt, no padding (Mi-cloud PIN-encrypted LTMK)

    public func cbcDecryptNoPadding(_ ciphertext: [UInt8], iv: [UInt8]) -> [UInt8] {
        precondition(iv.count == 16 && ciphertext.count % 16 == 0, "bad CBC input")
        var out = [UInt8]()
        out.reserveCapacity(ciphertext.count)
        var prev = iv
        var offset = 0
        while offset < ciphertext.count {
            let block = Array(ciphertext[offset..<offset + 16])
            var dec = decryptBlock(block)
            for i in 0..<16 { dec[i] ^= prev[i] }
            out.append(contentsOf: dec)
            prev = block
            offset += 16
        }
        return out
    }
}
