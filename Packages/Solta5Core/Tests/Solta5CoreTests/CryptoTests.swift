import XCTest
@testable import Solta5Core

final class CryptoTests: XCTestCase {
    private func hx(_ s: String) -> [UInt8] { Bytes.fromHex(s)! }

    func testAESFips197() {
        let aes = AES128(key: hx("000102030405060708090a0b0c0d0e0f"))
        let ct = aes.encryptBlock(hx("00112233445566778899aabbccddeeff"))
        XCTAssertEqual(Bytes.hex(ct), "69c4e0d86a7b0430d8cdb78070b4c55a")
        let pt = aes.decryptBlock(ct)
        XCTAssertEqual(Bytes.hex(pt), "00112233445566778899aabbccddeeff")
    }

    func testCBCNoPadDecrypt() {
        // key = MD5("123456"), fixed IV — the Mi-cloud PIN-encrypted LTMK path.
        let key = hx("e10adc3949ba59abbe56e057f20f883e") // MD5("123456")
        let aes = AES128(key: key)
        let plain = aes.cbcDecryptNoPadding(hx("91cda94212dcb9f8f1048c133b3697159133c00b61ccaad435e625cf0bbc4c17"),
                                            iv: hx("7aa4c68c590d4031b980d98b41023800"))
        XCTAssertEqual(Bytes.hex(plain), "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f")
    }

    func testCCMVectors() {
        let key = hx("0102030405060708090a0b0c0d0e0f10")
        let nonce = hx("101112131415161718191a1b")
        let cases: [(pt: String, ct: String)] = [
            ("", "d807c84f"),
            ("00", "b53aeeae0e"),
            ("0b20010001010202000000", "be8fc7b2966b4b9170ba8a229f336a"),
            ("aabbccddeeff00112233445566", "1f140a6f799549825289ceba9716fc4369"),
            ("0102030405060708090a0b0c0d0e0f10", "b4adc5b6926c4e9b79b081e3fc2c2bbd8a922583"),
            ("0102030405060708090a0b0c0d0e0f1011", "b4adc5b6926c4e9b79b081e3fc2c2bbdcb2782b478"),
        ]
        for c in cases {
            let ct = CCM.encrypt(key: key, nonce: nonce, plaintext: hx(c.pt), tagLength: 4)
            XCTAssertEqual(Bytes.hex(ct), c.ct, "encrypt pt=\(c.pt)")
            let dec = CCM.decrypt(key: key, nonce: nonce, ciphertextAndTag: hx(c.ct), tagLength: 4)
            XCTAssertEqual(dec.map { Bytes.hex($0) }, c.pt, "decrypt pt=\(c.pt)")
        }
        // tampered tag must be rejected
        var tampered = hx("be8fc7b2966b4b9170ba8a229f336a")
        tampered[tampered.count - 1] ^= 0xff
        XCTAssertNil(CCM.decrypt(key: key, nonce: nonce, ciphertextAndTag: tampered, tagLength: 4))
    }

    func testCRC32() {
        XCTAssertEqual(crc32([]), 0)
        XCTAssertEqual(crc32(Array("hello".utf8)), 907060870)
        XCTAssertEqual(crc32((0..<64).map { UInt8($0) }), 269405836)
    }

    func testRC4Drop1024() {
        let key = hx("7369676e65645f6e6f6e63655f6b65795f3132333435363738")
        let data = hx("7b22646964223a22313233222c226b65796964223a307d")
        XCTAssertEqual(Bytes.hex(rc4(key: key, data, drop: 1024)), "7c23ece8154250050017d382aef6b11a2bd451d74c448b")
    }

    func testEcdhHkdfSessionKey() throws {
        let kp = try SessionCrypto.keypair(fromRawPrivate: hx("11223344556677889900aabbccddeeff00112233445566778899aabbccddee01"))
        let devPub = hx("2fd02b55c848fefd6388921a1a5d0392c1d9307c08d45d15cf847f9d27421c748e617179256fa94f0e7e92c18e40271f27651bff611fdfdb19acbcdacc856346")
        let ltmk = hx("00112233445566778899aabbccddeeff102132435465768798a9bacbdcedfe0f")
        let (shared, sk) = try SessionCrypto.deriveSessionKey(priv: kp.priv, devicePublicRaw64: devPub, ltmk32: ltmk)
        XCTAssertEqual(Bytes.hex(shared), "6eef1794f7497d9ae115a7d107013fc94d39478b23df595aae47d23e047b3556")
        XCTAssertEqual(Bytes.hex(sk), "92b703ce9c438ee67fbb9b836197ec084e9b11da7ac531fadf54c216270ecacbce984c2111e1e5ffa97026146494530befd18a0f559fb23a0ef64f370ff6e373")
    }
}
