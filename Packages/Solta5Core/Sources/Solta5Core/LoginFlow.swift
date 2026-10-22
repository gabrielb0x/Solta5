import Crypto
import Foundation

/// Security-chip login (ECDH P-256 + HKDF + AES-CCM confirmation) — port of
/// `mobile/pwa/js/login.js` (stage A pubkey exchange, stage B confirmation).
public enum LoginFlow {
    public enum LoginError: Error, CustomStringConvertible {
        case transportNotUp
        case noDevicePubkey
        case rejected       // device replied 0x22 — wrong ltmk/pin
        case noResponse     // device never replied
        public var description: String {
            switch self {
            case .transportNotUp: return "transport did not come up (no MNG)"
            case .noDevicePubkey: return "Stage A: device public key not received"
            case .rejected: return "login rejected (0x22) — wrong LTMK/PIN"
            case .noResponse: return "login: no response from device"
            }
        }
    }

    struct StageA { let priv: P256.KeyAgreement.PrivateKey; let devPub: [UInt8]? }

    static func stageAPubkeyExchange(_ transport: Transport, keypair: SessionCrypto.Keypair) async throws -> StageA {
        transport.onLog?("  app pubkey (raw X||Y, \(keypair.rawPub.count)B): \(Bytes.hex(keypair.rawPub))")
        transport.clearRx()
        try await transport.write(Ch.control, [0x20, 0x00, 0x00])
        transport.onLog?("  >>> 0x0010: 20 00 00 (login-start)")
        try? await Task.sleep(nanoseconds: 200 * 1_000_000)

        let ok = try await transport.sendStream(channel: 3, payload: keypair.rawPub)
        if !ok { transport.onLog?("  [!] pubkey (CTR+DATA) not confirmed") }

        let dev = try await transport.recvMessageV2(timeoutMs: 6000, charSids: [Ch.login])
        return StageA(priv: keypair.priv, devPub: dev)
    }

    /// Returns true (0x21 OK), false (0x22 reject), or nil (no response).
    static func stageBConfirm(_ transport: Transport, priv: P256.KeyAgreement.PrivateKey,
                              devPub: [UInt8], ltmk32: [UInt8]) async throws -> Bool? {
        let (shared, sk) = try SessionCrypto.deriveSessionKey(priv: priv, devicePublicRaw64: devPub, ltmk32: ltmk32)
        lastSessionKey = sk
        let aesKey = Array(sk[16..<32])
        let crc = crc32(devPub)
        let plaintext = Bytes.u32le(crc) // little-endian

        transport.onLog?("  shared[:8]=\(Bytes.hex(Array(shared.prefix(8)))) sk[:8]=\(Bytes.hex(Array(sk.prefix(8))))")
        let enc = CCM.encrypt(key: aesKey, nonce: SessionCrypto.ccmNonce, plaintext: plaintext, tagLength: 4)
        transport.onLog?("  confirmation enc (\(enc.count)B): \(Bytes.hex(enc))")

        transport.lastCtrl = nil
        _ = try await transport.sendStream(channel: 5, payload: enc)
        // Return as soon as the 0x21/0x22 result lands instead of draining for 3 s.
        _ = await transport.waitForControl(timeoutMs: 3000)

        let res = transport.lastCtrl
        transport.onLog?("  --- device reply on 0x0010: \(res.map { Bytes.hex($0) } ?? "none") ---")
        if let res = res, res.first == 0x21 { return true }
        if let res = res, res.first == 0x22 { return false }
        return nil
    }

    static var lastSessionKey: [UInt8]?

    /// Full login (`connect` must already have been called). Returns the 64-byte session key.
    public static func login(_ transport: Transport, ltmk32: [UInt8]) async throws -> [UInt8] {
        guard try await transport.a4Handshake() else { throw LoginError.transportNotUp }
        // Device sometimes re-sends MNG — acknowledge again, like the Python main().
        // A short window is enough; the device keeps re-sending until it is acked.
        for (s, b) in await transport.drain(timeoutMs: 400) where s == Ch.login && b.count >= 3 && b[2] == 4 {
            var ack: [UInt8] = [0, 0, 5, 0]
            ack.append(UInt8(transport.pkgNum))
            ack.append(UInt8(transport.dmtu))
            try await transport.write(Ch.login, ack)
        }

        let a = try await stageAPubkeyExchange(transport, keypair: SessionCrypto.generateKeypair())
        guard let devPub = a.devPub, devPub.count >= 64 else { throw LoginError.noDevicePubkey }

        let ok = try await stageBConfirm(transport, priv: a.priv, devPub: devPub, ltmk32: ltmk32)
        switch ok {
        case true?: return lastSessionKey!
        case false?: throw LoginError.rejected
        default: throw LoginError.noResponse
        }
    }
}
