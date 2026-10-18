import XCTest
@testable import Solta5Core

/// Pure pieces of the Xiaomi account flow (no network).
final class XiaomiFlowTests: XCTestCase {
    private let ntf = URL(string: "https://account.xiaomi.com/fe/service/identity/authStart?sid=xiaomiio&context=Ab%2Bc%2F%3D12&_locale=en_US")!

    func testRawContextKeptEncoded() {
        XCTAssertEqual(XiaomiCloud.rawQueryValue(ntf, "context"), "Ab%2Bc%2F%3D12")
        XCTAssertEqual(XiaomiCloud.queryValue(ntf, "context"), "Ab+c/=12")
    }

    func testIdentityListURL() {
        XCTAssertEqual(XiaomiCloud.identityListURL(notificationURL: ntf, contextRaw: "x"),
                       "https://account.xiaomi.com/identity/list?sid=xiaomiio&context=Ab%2Bc%2F%3D12&_locale=en_US")
        let other = URL(string: "https://account.xiaomi.com/somewhere?context=abc")!
        XCTAssertEqual(XiaomiCloud.identityListURL(notificationURL: other, contextRaw: "abc"),
                       "https://account.xiaomi.com/identity/list?sid=xiaomiio&context=abc&_locale=en_US")
        let regional = URL(string: "https://eu.account.xiaomi.com/other?context=abc")!
        XCTAssertEqual(XiaomiCloud.identityListURL(notificationURL: regional, contextRaw: "abc"),
                       "https://eu.account.xiaomi.com/identity/list?sid=xiaomiio&context=abc&_locale=en_US")
    }

    func testVerificationMethodsFlagFirst() {
        XCTAssertEqual(XiaomiCloud.verificationMethods(fromIdentityList: ["flag": 4, "options": [8, 4]]), [.phone, .email])
        XCTAssertEqual(XiaomiCloud.verificationMethods(fromIdentityList: ["flag": 8, "options": [4, 8]]), [.email, .phone])
        XCTAssertEqual(XiaomiCloud.verificationMethods(fromIdentityList: ["options": [8]]), [.email])
        XCTAssertEqual(XiaomiCloud.verificationMethods(fromIdentityList: [:]), [])
    }

    func testParseJSONStripsPrefix() {
        let j = XiaomiCloud.parseJSON(Data("&&&START&&&{\"code\":0,\"_sign\":\"s\"}".utf8))
        XCTAssertEqual(XiaomiCloud.int(j?["code"]), 0)
        XCTAssertEqual(XiaomiCloud.string(j?["_sign"]), "s")
    }

    func testSsecurityFromPragma() {
        XCTAssertEqual(XiaomiCloud.ssecurity(fromPragma: "{\"nonce\":123,\"ssecurity\":\"abcdEFGH==\",\"psecurity\":\"x\"}"), "abcdEFGH==")
        XCTAssertNil(XiaomiCloud.ssecurity(fromPragma: "{\"nonce\":1}"))
    }

    func testDescribeKnownCodes() {
        XCTAssertEqual(XiaomiCloud.describe(["code": 70022], status: 200), "too many attempts — wait a few minutes and try again (code 70022)")
        XCTAssertEqual(XiaomiCloud.describe(["code": 12, "desc": "Nope"], status: 200), "Nope (code 12)")
        XCTAssertEqual(XiaomiCloud.describe(nil, status: 503), "unexpected reply from Xiaomi (HTTP 503)")
    }

    func testFormEncodeIsStrict() {
        XCTAssertEqual(XiaomiCloud.formEncode([("qs", "%3Fsid"), ("u", "a+b@c é")]), "qs=%253Fsid&u=a%2Bb%40c%20%C3%A9")
    }

    func testMakeURL() {
        XCTAssertEqual(XiaomiCloud.makeURL("/pass/getCode?icodeType=login")?.absoluteString,
                       "https://account.xiaomi.com/pass/getCode?icodeType=login")
        let base = URL(string: "https://account.xiaomi.com/identity/result/check?x=1")!
        XCTAssertEqual(XiaomiCloud.makeURL("/pass/serviceLoginAuth2/end?a=b", relativeTo: base)?.absoluteString,
                       "https://account.xiaomi.com/pass/serviceLoginAuth2/end?a=b")
    }

    func testResultCheckURLInBody() {
        let html = "<a href=\"https://account.xiaomi.com/identity/result/check?sid=xiaomiio&context=abc\">go</a>"
        XCTAssertEqual(XiaomiCloud.resultCheckURL(in: html), "https://account.xiaomi.com/identity/result/check?sid=xiaomiio&context=abc")
    }

    func testMiBeaconFromRealScooter() {
        // Captured from the user's Scooter 5 Pro (docs/BLE.md §8).
        let b = MiBeacon(serviceData: Bytes.fromHex("1055d3500088dede5c192c")!)
        XCTAssertEqual(b?.frameControl, 0x5510)
        XCTAssertEqual(b?.productId, 0x50d3)
        XCTAssertEqual(b?.mac, "2C:19:5C:DE:DE:88")
        XCTAssertEqual(b?.isScooter5Pro, true)
        XCTAssertNil(MiBeacon(serviceData: [0x00, 0x00]))
    }

    func testNormalizeMac() {
        XCTAssertEqual(MiBeacon.normalizeMac("2c195cdede88"), "2C:19:5C:DE:DE:88")
        XCTAssertEqual(MiBeacon.normalizeMac("2c-19-5c-de-de-88"), "2C:19:5C:DE:DE:88")
        XCTAssertNil(MiBeacon.normalizeMac("2c19"))
    }
}
