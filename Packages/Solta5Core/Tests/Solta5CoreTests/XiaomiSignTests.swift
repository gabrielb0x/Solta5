import XCTest
@testable import Solta5Core

final class XiaomiSignTests: XCTestCase {
    func testSignedNonce() {
        let signed = XiaomiCloud.signedNonce(ssecurityB64: "AAECAwQFBgcICQoLDA0ODw==", nonceB64: "AAECAwQFBgcAAeJA")
        XCTAssertEqual(signed, "ZEhNFxiPMgf7zDdFyGyAgk53gqhe7dm5jrKKha5BJZo=")
    }

    func testEncSignature() {
        let params: [(String, String)] = [("data", "{\"type\":\"own\"}"), ("rc4_hash__", "ZXhhbXBsZQ==")]
        let sig = XiaomiCloud.encSignature(url: "https://de.api.io.mi.com/app/share/askbluetoothkey",
                                           method: "POST",
                                           signedNonceB64: "ZEhNFxiPMgf7zDdFyGyAgk53gqhe7dm5jrKKha5BJZo=",
                                           params: params)
        XCTAssertEqual(sig, "J06Awz+82yiBXi4xVv5UxjYXM0A=")
    }

    func testApiURL() {
        XCTAssertEqual(XiaomiCloud.apiURL("cn"), "https://api.io.mi.com/app")
        XCTAssertEqual(XiaomiCloud.apiURL("de"), "https://de.api.io.mi.com/app")
    }
}
