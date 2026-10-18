import Crypto
import Foundation

/// ECDH P-256 + HKDF-SHA256 session-key derivation — the Swift port of
/// `deriveSessionKey` in `mobile/pwa/js/login.js` (and `dreame_auth.py`).
public enum SessionCrypto {
    public static let loginSalt = Array("smartcfg-login-salt".utf8)
    public static let loginInfo = Array("smartcfg-login-info".utf8)
    /// bytes(range(0x10, 0x1c)) — the 12-byte CCM nonce used for the login confirmation.
    public static let ccmNonce: [UInt8] = Array(0x10...0x1b)

    public struct Keypair {
        public let priv: P256.KeyAgreement.PrivateKey
        /// Raw public key X||Y (64 bytes) — matches APK `getRawPublicKey`.
        public let rawPub: [UInt8]
    }

    public static func generateKeypair() -> Keypair {
        let priv = P256.KeyAgreement.PrivateKey()
        return Keypair(priv: priv, rawPub: [UInt8](priv.publicKey.rawRepresentation))
    }

    /// Build a keypair from a known 32-byte scalar (used by tests for determinism).
    public static func keypair(fromRawPrivate raw: [UInt8]) throws -> Keypair {
        let priv = try P256.KeyAgreement.PrivateKey(rawRepresentation: Data(raw))
        return Keypair(priv: priv, rawPub: [UInt8](priv.publicKey.rawRepresentation))
    }

    /// (shared, sessionKey): shared = ECDH X-coordinate (32 B); sk = HKDF(shared‖ltmk) 64 B.
    public static func deriveSessionKey(priv: P256.KeyAgreement.PrivateKey,
                                        devicePublicRaw64: [UInt8],
                                        ltmk32: [UInt8]) throws -> (shared: [UInt8], sk: [UInt8]) {
        let devPub = try P256.KeyAgreement.PublicKey(rawRepresentation: Data(devicePublicRaw64))
        let secret = try priv.sharedSecretFromKeyAgreement(with: devPub)
        let shared = secret.withUnsafeBytes { Array($0) }

        let ikm = SymmetricKey(data: shared + ltmk32)
        let derived = HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm,
                                             salt: Data(loginSalt),
                                             info: Data(loginInfo),
                                             outputByteCount: 64)
        let sk = derived.withUnsafeBytes { Array($0) }
        return (shared, sk)
    }
}
