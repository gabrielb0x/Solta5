import Foundation

/// AES-CCM (RFC 3610) built from the raw AES-128 block — a direct, byte-exact
/// equivalent of `mobile/pwa/js/aes-ccm.js`, which was verified against Python
/// `cryptography.AESCCM`. The scooter protocol uses: 12-byte nonce (=> L=3),
/// no associated data, configurable tag length (login + session use tag=4).
public enum CCM {
    private static func buildB0(nonce: [UInt8], L: Int, M: Int, plaintextLen: Int) -> [UInt8] {
        // Adata = 0, so the top flag bit stays clear.
        let flags = UInt8((((M - 2) / 2) << 3) | (L - 1))
        var q = [UInt8](repeating: 0, count: L)
        var n = plaintextLen
        var i = L - 1
        while i >= 0 {
            q[i] = UInt8(n & 0xff)
            n >>= 8
            i -= 1
        }
        return [flags] + nonce + q
    }

    private static func counterBlock(nonce: [UInt8], L: Int, counter: Int) -> [UInt8] {
        let flagsA = UInt8(L - 1)
        var ctr = [UInt8](repeating: 0, count: L)
        var n = counter
        var i = L - 1
        while i >= 0 {
            ctr[i] = UInt8(n & 0xff)
            n >>= 8
            i -= 1
        }
        return [flagsA] + nonce + ctr
    }

    private static func cbcMac(_ aes: AES128, b0: [UInt8], paddedPlaintext: [UInt8]) -> [UInt8] {
        var mac = aes.encryptBlock(b0)
        var offset = 0
        while offset < paddedPlaintext.count {
            var block = Array(paddedPlaintext[offset..<offset + 16])
            for i in 0..<16 { block[i] ^= mac[i] }
            mac = aes.encryptBlock(block)
            offset += 16
        }
        return mac
    }

    private static func zeroPad16(_ data: [UInt8]) -> [UInt8] {
        let rem = data.count % 16
        if rem == 0 { return data }
        return data + [UInt8](repeating: 0, count: 16 - rem)
    }

    /// Keystream of `blocks` counter blocks starting at counter 0 (S0, S1, ...).
    private static func keystream(_ aes: AES128, nonce: [UInt8], L: Int, blocks: Int) -> [UInt8] {
        var ks = [UInt8]()
        ks.reserveCapacity(blocks * 16)
        for i in 0..<blocks {
            ks.append(contentsOf: aes.encryptBlock(counterBlock(nonce: nonce, L: L, counter: i)))
        }
        return ks
    }

    /// Returns ciphertext || tag (tag is `tagLength` bytes). Matches Python
    /// `AESCCM(key, tag_length=M).encrypt(nonce, plaintext, None)`.
    public static func encrypt(key: [UInt8], nonce: [UInt8], plaintext: [UInt8], tagLength M: Int = 4) -> [UInt8] {
        precondition(nonce.count == 12, "CCM nonce must be 12 bytes")
        let L = 15 - nonce.count // = 3
        let aes = AES128(key: key)

        let b0 = buildB0(nonce: nonce, L: L, M: M, plaintextLen: plaintext.count)
        let macFull = cbcMac(aes, b0: b0, paddedPlaintext: zeroPad16(plaintext))
        let t = Array(macFull[0..<M])

        let needBlocks = 1 + (plaintext.count + 15) / 16
        let ks = keystream(aes, nonce: nonce, L: L, blocks: needBlocks)
        let s0 = Array(ks[0..<16])

        var ct = [UInt8](repeating: 0, count: plaintext.count)
        for i in 0..<plaintext.count { ct[i] = plaintext[i] ^ ks[16 + i] }

        var u = [UInt8](repeating: 0, count: M)
        for i in 0..<M { u[i] = t[i] ^ s0[i] }

        return ct + u
    }

    /// Returns plaintext, or nil on tag mismatch (equivalent to Python InvalidTag).
    public static func decrypt(key: [UInt8], nonce: [UInt8], ciphertextAndTag: [UInt8], tagLength M: Int = 4) -> [UInt8]? {
        precondition(nonce.count == 12, "CCM nonce must be 12 bytes")
        guard ciphertextAndTag.count >= M else { return nil }
        let L = 15 - nonce.count
        let aes = AES128(key: key)

        let ct = Array(ciphertextAndTag[0..<ciphertextAndTag.count - M])
        let tag = Array(ciphertextAndTag[ciphertextAndTag.count - M..<ciphertextAndTag.count])

        let needBlocks = 1 + (ct.count + 15) / 16
        let ks = keystream(aes, nonce: nonce, L: L, blocks: needBlocks)
        let s0 = Array(ks[0..<16])

        var pt = [UInt8](repeating: 0, count: ct.count)
        for i in 0..<ct.count { pt[i] = ct[i] ^ ks[16 + i] }

        let b0 = buildB0(nonce: nonce, L: L, M: M, plaintextLen: pt.count)
        let macFull = cbcMac(aes, b0: b0, paddedPlaintext: zeroPad16(pt))

        var ok = true
        for i in 0..<M where (macFull[i] ^ s0[i]) != tag[i] { ok = false }
        return ok ? pt : nil
    }
}
