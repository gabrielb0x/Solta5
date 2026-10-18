import XCTest
@testable import Solta5Core

final class CookieJarTests: XCTestCase {
    private let account = URL(string: "https://account.xiaomi.com/pass/serviceLogin")!
    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    func testSplitKeepsExpiresComma() {
        let header = "ick=abc; Path=/; Expires=Thu, 01-Jan-2099 00:00:00 GMT, identity_session=xyz; Domain=.account.xiaomi.com; Path=/; HttpOnly"
        let parts = CookieJar.splitSetCookieHeader(header)
        XCTAssertEqual(parts.count, 2)
        XCTAssertTrue(parts[0].hasPrefix("ick=abc"))
        XCTAssertTrue(parts[1].hasPrefix("identity_session=xyz"))
    }

    func testStoreAndMatchDomainCookie() {
        let jar = CookieJar()
        jar.store(setCookieHeader: "passToken=P1; Domain=.xiaomi.com; Path=/, ick=I1; Path=/", from: account, now: now)
        XCTAssertEqual(jar.value("passToken"), "P1")
        XCTAssertEqual(jar.value("ick"), "I1")
        // Domain cookie reaches sibling subdomains, host-only cookie does not.
        let other = URL(string: "https://sts.xiaomi.com/x")!
        XCTAssertEqual(jar.value("passToken", for: other), "P1")
        XCTAssertNil(jar.value("ick", for: other))
        XCTAssertNil(jar.value("passToken", for: URL(string: "https://api.io.mi.com/app")!))
    }

    func testHeaderAndOverride() {
        let jar = CookieJar()
        jar.set("deviceId", "abcdef", domain: "xiaomi.com")
        jar.set("userId", "1", domain: "xiaomi.com")
        let header = jar.header(for: account, extra: [("userId", "me@example.com")]) ?? ""
        XCTAssertTrue(header.contains("deviceId=abcdef"))
        XCTAssertTrue(header.contains("userId=me@example.com"))
        XCTAssertFalse(header.contains("userId=1"))
    }

    func testExpiredCookieIsRemoved() {
        let jar = CookieJar()
        jar.store(setCookieHeader: "serviceToken=T; Path=/", from: account, now: now)
        XCTAssertEqual(jar.value("serviceToken"), "T")
        jar.store(setCookieHeader: "serviceToken=; Path=/; Expires=Thu, 01-Jan-1970 00:00:10 GMT", from: account, now: now)
        XCTAssertNil(jar.value("serviceToken"))
        jar.store(setCookieHeader: "a=1; Max-Age=60", from: account, now: now)
        jar.store(setCookieHeader: "a=1; Max-Age=0", from: account, now: now)
        XCTAssertNil(jar.value("a"))
    }

    func testForeignDomainRejected() {
        let jar = CookieJar()
        jar.store(setCookieHeader: "evil=1; Domain=example.com", from: account, now: now)
        XCTAssertNil(jar.value("evil"))
    }

    func testReplaceSameCookie() {
        let jar = CookieJar()
        jar.store(setCookieHeader: "x=1; Path=/", from: account, now: now)
        jar.store(setCookieHeader: "x=2; Path=/", from: account, now: now)
        XCTAssertEqual(jar.all.filter { $0.name == "x" }.count, 1)
        XCTAssertEqual(jar.value("x"), "2")
    }
}
