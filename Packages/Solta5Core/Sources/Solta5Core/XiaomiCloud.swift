import Crypto
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Xiaomi Cloud connector — Swift port of `tools/xct/token_extractor.py` (password +
/// QR login, RC4+signature request encryption) and `webui/micloud_ltmk.py`
/// (`askbluetoothkey` -> LTMK). The signing primitives are pure static functions so
/// they can be unit-tested; the networking is async.
///
/// The password flow handles Xiaomi's identity check the way the official web flow
/// does: `identity/list` says whether the account verifies by SMS (flag 4) or email
/// (flag 8), the code is sent with the matching endpoint and the session's `ick`
/// cookie, and Xiaomi's answer is reported back instead of being assumed.
public final class XiaomiCloud {
    public static let servers = ["cn", "de", "us", "ru", "tw", "sg", "in", "i2"]
    /// Fixed IV baked into the Mi Home APK for PIN-encrypted shared keys.
    public static let ltmkIV: [UInt8] = Bytes.fromHex("7aa4c68c590d4031b980d98b41023800")!
    static let accountBase = "https://account.xiaomi.com"

    public private(set) var agent: String
    public private(set) var deviceId: String
    public var ssecurity: String?
    public var serviceToken: String?
    public var userId: String?

    public let cookies = CookieJar()
    private let session: URLSession
    /// One line per HTTP hop (method, host/path, status, Xiaomi `code`) — never bodies,
    /// cookies or tokens. Shown in the app's sign-in log to diagnose a failing login.
    public var onLog: ((String) -> Void)?

    // password-login scratch
    private var sign: String?
    private var signUser: String?
    private var verification: Verification?

    public init() {
        agent = XiaomiCloud.generateAgent()
        deviceId = XiaomiCloud.generateDeviceId()
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieAcceptPolicy = .never
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        session = URLSession(configuration: config, delegate: RedirectBlocker(), delegateQueue: nil)
    }

    /// Redirects are followed by hand in `request` so every hop's cookies and headers are seen.
    private final class RedirectBlocker: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    // MARK: - Persistable session (mirrors secrets/micloud_session.json)

    public struct SavedSession: Codable {
        public var userId: String
        public var ssecurity: String
        public var serviceToken: String
        public var agent: String
        public var deviceId: String
    }

    public func exportSession() -> SavedSession? {
        guard let userId = userId, let ssecurity = ssecurity, let serviceToken = serviceToken else { return nil }
        return SavedSession(userId: userId, ssecurity: ssecurity, serviceToken: serviceToken, agent: agent, deviceId: deviceId)
    }

    public func restore(_ s: SavedSession) {
        userId = s.userId; ssecurity = s.ssecurity; serviceToken = s.serviceToken
        agent = s.agent; deviceId = s.deviceId
    }

    public var isLoggedIn: Bool { userId != nil && ssecurity != nil && serviceToken != nil }

    /// Forget tokens, cookies and any half-finished login.
    public func logout() {
        userId = nil; ssecurity = nil; serviceToken = nil
        resetLoginState()
    }

    private func resetLoginState() {
        sign = nil; signUser = nil; verification = nil
        cookies.removeAll()
        for domain in ["mi.com", "xiaomi.com"] {
            cookies.set("sdkVersion", "accountsdk-18.8.15", domain: domain)
            cookies.set("deviceId", deviceId, domain: domain)
        }
    }

    // MARK: - Pure signing primitives (unit-tested)

    public static func apiURL(_ country: String) -> String {
        "https://" + (country == "cn" ? "" : country + ".") + "api.io.mi.com/app"
    }

    public static func signedNonce(ssecurityB64: String, nonceB64: String) -> String {
        guard let sec = Data(base64Encoded: ssecurityB64), let nonce = Data(base64Encoded: nonceB64) else { return "" }
        let digest = SHA256.hash(data: sec + nonce)
        return Data(digest).base64EncodedString()
    }

    public static func generateNonce(millis: Int64, randomPrefix: [UInt8]? = nil) -> String {
        var bytes = randomPrefix ?? (0..<8).map { _ in UInt8.random(in: 0...255) }
        let minute = UInt32(truncatingIfNeeded: millis / 60000)
        bytes.append(UInt8((minute >> 24) & 0xff))
        bytes.append(UInt8((minute >> 16) & 0xff))
        bytes.append(UInt8((minute >> 8) & 0xff))
        bytes.append(UInt8(minute & 0xff))
        return Data(bytes).base64EncodedString()
    }

    /// SHA1-based enc signature over ordered params. Matches `generate_enc_signature`.
    public static func encSignature(url: String, method: String, signedNonceB64: String, params: [(String, String)]) -> String {
        let urlPart = (url.components(separatedBy: "com").dropFirst().first ?? "").replacingOccurrences(of: "/app/", with: "/")
        var parts = [method.uppercased(), urlPart]
        for (k, v) in params { parts.append("\(k)=\(v)") }
        parts.append(signedNonceB64)
        let joined = parts.joined(separator: "&")
        let digest = Insecure.SHA1.hash(data: Data(joined.utf8))
        return Data(digest).base64EncodedString()
    }

    /// RC4-drop1024 encrypt a param value, base64-encoded (matches `encrypt_rc4`).
    public static func encryptRc4Param(signedNonceB64: String, value: String) -> String {
        guard let key = Data(base64Encoded: signedNonceB64) else { return "" }
        let out = rc4(key: [UInt8](key), [UInt8](value.utf8), drop: 1024)
        return Data(out).base64EncodedString()
    }

    /// RC4-drop1024 decrypt a base64 response body (matches `decrypt_rc4`).
    public static func decryptRc4Body(signedNonceB64: String, base64Body: String) -> Data? {
        guard let key = Data(base64Encoded: signedNonceB64), let ct = Data(base64Encoded: base64Body) else { return nil }
        return Data(rc4(key: [UInt8](key), [UInt8](ct), drop: 1024))
    }

    public static func generateAgent() -> String {
        let agentId = (0..<13).map { _ in Character(UnicodeScalar(UInt8.random(in: 65...69))) }
        let randomText = (0..<18).map { _ in Character(UnicodeScalar(UInt8.random(in: 97...122))) }
        return "\(String(randomText))-\(String(agentId)) APP/com.xiaomi.mihome APPV/10.5.201"
    }

    public static func generateDeviceId() -> String {
        String((0..<6).map { _ in Character(UnicodeScalar(UInt8.random(in: 97...122))) })
    }

    // MARK: - Pure helpers for the account flow (unit-tested)

    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    static func percentEncode(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: unreserved) ?? s
    }

    static func formEncode(_ fields: [(String, String)]) -> String {
        fields.map { "\(percentEncode($0.0))=\(percentEncode($0.1))" }.joined(separator: "&")
    }

    /// Absolute URL for `s`: relative to `base` when given, else to the account host.
    static func makeURL(_ s: String, relativeTo base: URL? = nil) -> URL? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let candidate = (base == nil && trimmed.hasPrefix("/")) ? accountBase + trimmed : trimmed
        if let u = URL(string: candidate, relativeTo: base) { return u.absoluteURL }
        // Tolerate stray characters some redirects leave unescaped.
        var allowed = CharacterSet.urlQueryAllowed
        allowed.insert(charactersIn: "%#")
        if let enc = candidate.addingPercentEncoding(withAllowedCharacters: allowed),
           let u = URL(string: enc, relativeTo: base) { return u.absoluteURL }
        return nil
    }

    /// A query parameter exactly as it appears in the URL (still percent-encoded), so
    /// it can be passed on verbatim without a decode/re-encode round trip.
    static func rawQueryValue(_ url: URL, _ name: String) -> String? {
        guard let query = URLComponents(url: url, resolvingAgainstBaseURL: true)?.percentEncodedQuery else { return nil }
        for pair in query.split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1)
            if kv.count == 2, kv[0] == name { return String(kv[1]) }
        }
        return nil
    }

    static func queryValue(_ url: URL, _ name: String) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: true)?.queryItems?.first(where: { $0.name == name })?.value
    }

    /// `identity/list` lives next to the `authStart` page `notificationUrl` points at.
    static func identityListURL(notificationURL: URL, contextRaw: String) -> String {
        let s = notificationURL.absoluteString
        for page in ["fe/service/identity/authStart", "identity/authStart"] where s.contains(page) {
            return s.replacingOccurrences(of: page, with: "identity/list")
        }
        let base = notificationURL.host.map { "https://\($0)" } ?? accountBase
        return base + "/identity/list?sid=xiaomiio&context=\(contextRaw)&_locale=en_US"
    }

    static func parseJSON(_ data: Data) -> [String: Any]? {
        let text = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "&&&START&&&", with: "")
        guard let d = text.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
    }

    static func int(_ v: Any?) -> Int? {
        if let i = v as? Int { return i }
        if let n = v as? NSNumber { return n.intValue }
        if let s = v as? String { return Int(s) }
        return nil
    }

    static func string(_ v: Any?) -> String? {
        if let s = v as? String { return s.isEmpty ? nil : s }
        if let i = v as? Int { return String(i) }
        if let n = v as? NSNumber { return n.stringValue }
        return nil
    }

    /// `ssecurity` out of an `extension-pragma` header (`{"nonce":…,"ssecurity":"…",…}`).
    static func ssecurity(fromPragma pragma: String) -> String? {
        guard let j = parseJSON(Data(pragma.utf8)), let s = string(j["ssecurity"]), s.count > 4 else { return nil }
        return s
    }

    /// Verification methods offered by an `identity/list` answer, preferred one first.
    static func verificationMethods(fromIdentityList j: [String: Any]) -> [TwoFactorMethod] {
        var methods = ((j["options"] as? [Any]) ?? []).compactMap { int($0) }.compactMap(TwoFactorMethod.init(rawValue:))
        if let flag = int(j["flag"]).flatMap(TwoFactorMethod.init(rawValue:)) {
            methods.removeAll { $0 == flag }
            methods.insert(flag, at: 0)
        }
        var seen = Set<TwoFactorMethod>()
        return methods.filter { seen.insert($0).inserted }
    }

    /// Human message for a non-zero Xiaomi account answer.
    static func describe(_ j: [String: Any]?, status: Int) -> String {
        guard let j = j else { return "unexpected reply from Xiaomi (HTTP \(status))" }
        let code = int(j["code"])
        let text = ["tips", "desc", "description", "message", "info"].lazy.compactMap { string(j[$0]) }.first
        let known: String?
        switch code {
        case 70014?: known = "the code is wrong or has expired"
        case 70016?: known = "invalid username or password"
        case 70022?, 70023?: known = "too many attempts — wait a few minutes and try again"
        case 87001?: known = "the captcha is wrong"
        case 20003?, 70002?: known = "this Xiaomi account does not exist"
        default: known = nil
        }
        let body = known ?? text ?? "Xiaomi refused the request"
        return code.map { "\(body) (code \($0))" } ?? body
    }

    // MARK: - Errors

    public enum CloudError: Error, CustomStringConvertible, Equatable {
        case notLoggedIn
        case http(Int)
        case badResponse(String)
        case invalidCredentials
        case rejected(String)
        case cloudRejected(Int?)
        case pinRequired
        case unexpected(String)
        public var description: String {
            switch self {
            case .notLoggedIn: return "no active Mi Cloud session — sign in first"
            case .http(let c): return "Xiaomi answered HTTP \(c)"
            case .badResponse(let s): return "unexpected cloud response: \(s)"
            case .invalidCredentials: return "invalid username or password"
            case .rejected(let s): return s
            case .cloudRejected(let c): return "cloud refused (code=\(c.map(String.init) ?? "?"))"
            case .pinRequired: return "a sharing PIN is required to decrypt this key"
            case .unexpected(let s): return s
            }
        }
    }

    // MARK: - HTTP

    struct Response {
        let data: Data
        let http: HTTPURLResponse
        /// URL of the last hop.
        let url: URL
        /// Every `extension-pragma` header seen along the redirect chain.
        let pragmas: [String]
        var status: Int { http.statusCode }
        var text: String { String(decoding: data, as: UTF8.self) }
        var json: [String: Any]? { XiaomiCloud.parseJSON(data) }
        func header(_ name: String) -> String? { http.value(forHTTPHeaderField: name) }
    }

    private func request(_ method: String, _ urlString: String, form: [(String, String)]? = nil,
                         cookies extraCookies: [(String, String)] = [], headers: [(String, String)] = [],
                         useJar: Bool = true, followRedirects: Bool = true,
                         timeout: TimeInterval = 20) async throws -> Response {
        guard var url = XiaomiCloud.makeURL(urlString) else { throw CloudError.unexpected("bad URL: \(urlString)") }
        var method = method
        var body = form
        var extra = extraCookies
        var pragmas = [String]()
        for _ in 0..<12 {
            try Task.checkCancellation()
            var req = URLRequest(url: url, timeoutInterval: timeout)
            req.httpMethod = method
            req.httpShouldHandleCookies = false
            req.setValue(agent, forHTTPHeaderField: "User-Agent")
            for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
            let cookieHeader = useJar ? cookies.header(for: url, extra: extra)
                : (extra.isEmpty ? nil : extra.map { "\($0.0)=\($0.1)" }.joined(separator: "; "))
            if let cookieHeader = cookieHeader { req.setValue(cookieHeader, forHTTPHeaderField: "Cookie") }
            if let body = body {
                req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
                req.httpBody = Data(XiaomiCloud.formEncode(body).utf8)
            }
            let (data, resp) = try await session.data(for: req)
            guard let http = resp as? HTTPURLResponse else { throw CloudError.badResponse("no HTTP response") }
            if useJar { cookies.store(setCookieHeader: http.value(forHTTPHeaderField: "Set-Cookie"), from: url) }
            if let onLog = onLog {
                let j = XiaomiCloud.parseJSON(data)
                let code = XiaomiCloud.int(j?["code"]).map { " code=\($0)" } ?? ""
                let desc = (XiaomiCloud.string(j?["desc"]) ?? XiaomiCloud.string(j?["description"])).map { " \"\($0.prefix(80))\"" } ?? ""
                onLog("\(method) \(url.host ?? "")\(url.path) → \(http.statusCode)\(code)\(desc)")
            }
            if let p = http.value(forHTTPHeaderField: "extension-pragma") { pragmas.append(p) }
            if followRedirects, [301, 302, 303, 307, 308].contains(http.statusCode),
               let location = http.value(forHTTPHeaderField: "Location"),
               let next = XiaomiCloud.makeURL(location, relativeTo: url) {
                url = next
                method = "GET"
                body = nil
                extra = []
                continue
            }
            return Response(data: data, http: http, url: url, pragmas: pragmas)
        }
        throw CloudError.badResponse("too many redirects")
    }

    private func currentMillis() -> Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

    // MARK: - Encrypted API call

    public func executeApiCallEncrypted(_ urlString: String, dataJson: String) async throws -> [String: Any]? {
        guard let ssecurity = ssecurity, let serviceToken = serviceToken, let userId = userId else {
            throw CloudError.notLoggedIn
        }
        let nonceB64 = XiaomiCloud.generateNonce(millis: currentMillis())
        let signedNonceB64 = XiaomiCloud.signedNonce(ssecurityB64: ssecurity, nonceB64: nonceB64)

        var params: [(String, String)] = [("data", dataJson)]
        let rc4Hash = XiaomiCloud.encSignature(url: urlString, method: "POST", signedNonceB64: signedNonceB64, params: params)
        params.append(("rc4_hash__", rc4Hash))
        params = params.map { ($0.0, XiaomiCloud.encryptRc4Param(signedNonceB64: signedNonceB64, value: $0.1)) }
        let signature = XiaomiCloud.encSignature(url: urlString, method: "POST", signedNonceB64: signedNonceB64, params: params)
        var fields = params
        fields.append(("signature", signature))
        fields.append(("ssecurity", ssecurity))
        fields.append(("_nonce", nonceB64))

        let apiCookies: [(String, String)] = [
            ("userId", userId), ("yetAnotherServiceToken", serviceToken), ("serviceToken", serviceToken),
            ("locale", "en_GB"), ("timezone", "GMT+02:00"), ("is_daylight", "1"),
            ("dst_offset", "3600000"), ("channel", "MI_APP_STORE"),
        ]
        let apiHeaders: [(String, String)] = [
            ("Accept-Encoding", "identity"),
            ("x-xiaomi-protocal-flag-cli", "PROTOCAL-HTTP2"),
            ("MIOT-ENCRYPT-ALGORITHM", "ENCRYPT-RC4"),
        ]
        let r = try await request("POST", urlString, form: fields, cookies: apiCookies, headers: apiHeaders,
                                  useJar: false, followRedirects: false)
        guard r.status == 200 else { throw CloudError.http(r.status) }
        let text = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let decrypted = XiaomiCloud.decryptRc4Body(signedNonceB64: signedNonceB64, base64Body: text),
           let obj = (try? JSONSerialization.jsonObject(with: decrypted)) as? [String: Any] {
            return obj
        }
        // Errors (expired token, bad signature) come back as plain JSON.
        return r.json
    }

    // MARK: - Password login

    public enum PasswordLoginResult: Equatable {
        case loggedIn
        /// Xiaomi wants a captcha: show the image and call `loginPassword` again with `captcha:`.
        case captcha(image: Data, wrongAnswer: Bool)
        /// Identity check required — a code is sent with `sendVerificationCode`.
        case verificationRequired(TwoFactorChallenge)
    }

    public func loginPassword(username: String, password: String, captcha: String? = nil) async throws -> PasswordLoginResult {
        // A captcha answer belongs to the session (and `_sign`) that fetched the image.
        if captcha == nil || sign == nil || signUser != username {
            resetLoginState()
            let r1 = try await request("GET", XiaomiCloud.accountBase + "/pass/serviceLogin?sid=xiaomiio&_json=true",
                                       cookies: [("userId", username)])
            guard r1.status == 200, let j1 = r1.json else { throw CloudError.http(r1.status) }
            if let sec = XiaomiCloud.string(j1["ssecurity"]), sec.count > 4, let loc = XiaomiCloud.string(j1["location"]) {
                ssecurity = sec
                userId = XiaomiCloud.string(j1["userId"])
                try await fetchServiceToken(location: loc)
                return .loggedIn
            }
            guard let s = XiaomiCloud.string(j1["_sign"]) else { throw CloudError.badResponse("serviceLogin returned no _sign") }
            sign = s
            signUser = username
        }

        let hash = Insecure.MD5.hash(data: Data(password.utf8)).map { String(format: "%02X", $0) }.joined()
        var fields: [(String, String)] = [
            ("sid", "xiaomiio"), ("hash", hash),
            ("callback", "https://sts.api.io.mi.com/sts"),
            ("qs", "%3Fsid%3Dxiaomiio%26_json%3Dtrue"),
            ("user", username), ("_sign", sign ?? ""), ("_json", "true"),
        ]
        var url = XiaomiCloud.accountBase + "/pass/serviceLoginAuth2?_json=true"
        if let captcha = captcha {
            fields.append(("captCode", captcha))
            url += "&_dc=\(currentMillis())"
        }
        let r2 = try await request("POST", url, form: fields, followRedirects: false)
        guard r2.status == 200, let j2 = r2.json else { throw CloudError.http(r2.status) }
        let code = XiaomiCloud.int(j2["code"])

        if let sec = XiaomiCloud.string(j2["ssecurity"]), sec.count > 4 {
            ssecurity = sec
            userId = XiaomiCloud.string(j2["userId"]) ?? userId
            guard let location = XiaomiCloud.string(j2["location"]) else { throw CloudError.badResponse("no location") }
            try await fetchServiceToken(location: location)
            sign = nil; signUser = nil
            return .loggedIn
        }
        if let ntf = XiaomiCloud.string(j2["notificationUrl"]) {
            return .verificationRequired(try await startVerification(notificationUrl: ntf))
        }
        if let cap = XiaomiCloud.string(j2["captchaUrl"]) {
            return .captcha(image: try await captchaImage(cap), wrongAnswer: captcha != nil)
        }
        if code == 70016 { throw CloudError.invalidCredentials }
        throw CloudError.rejected(XiaomiCloud.describe(j2, status: r2.status))
    }

    /// Download a captcha image. The response sets the `ick` cookie the answer must travel with.
    public func captchaImage(_ urlString: String) async throws -> Data {
        let r = try await request("GET", urlString)
        guard r.status == 200, !r.data.isEmpty else { throw CloudError.http(r.status) }
        return r.data
    }

    private func fetchServiceToken(location: String) async throws {
        let r = try await request("GET", location)
        guard r.status == 200 else { throw CloudError.http(r.status) }
        guard let token = cookies.value("serviceToken") else { throw CloudError.badResponse("serviceToken cookie not found") }
        serviceToken = token
        if userId == nil { userId = cookies.value("userId") }
    }

    // MARK: - Identity verification (2FA)

    public enum TwoFactorMethod: Int, CaseIterable, Hashable {
        case phone = 4
        case email = 8
        public var label: String { self == .phone ? "SMS" : "email" }
    }

    public struct TwoFactorChallenge: Equatable {
        /// Methods the account offers, Xiaomi's preferred one first.
        public let methods: [TwoFactorMethod]
        /// Masked phone number / email address, when Xiaomi includes them.
        public let destinations: [TwoFactorMethod: String]
        /// Xiaomi's own verification page — a fallback that can send the code itself.
        public let verifyPageURL: URL
    }

    public enum SendCodeResult: Equatable {
        case sent(TwoFactorMethod)
        /// Xiaomi wants a captcha before sending: call again with `captcha:`.
        case captcha(Data)
        case failed(String)
    }

    struct Verification {
        let notificationURL: URL
        let contextRaw: String
        var methods: [TwoFactorMethod]
        var method: TwoFactorMethod
        /// Identity calls stay on the host that issued the check (account. or a regional eu./… host).
        var base: String {
            notificationURL.host.map { "https://\($0)" } ?? XiaomiCloud.accountBase
        }
    }

    /// Cookies the identity endpoints key the check on, forwarded whatever domain set them.
    private func identityCookies() -> [(String, String)] {
        ["identity_session", "ick"].compactMap { name in cookies.value(name).map { (name, $0) } }
    }

    private func startVerification(notificationUrl: String) async throws -> TwoFactorChallenge {
        guard let ntfURL = XiaomiCloud.makeURL(notificationUrl) else { throw CloudError.badResponse("bad verification URL") }
        // authStart sets the identity cookies the next calls need.
        _ = try? await request("GET", ntfURL.absoluteString)
        guard let ctx = XiaomiCloud.rawQueryValue(ntfURL, "context") else {
            throw CloudError.badResponse("verification URL has no context")
        }
        let list = try? await request("GET", XiaomiCloud.identityListURL(notificationURL: ntfURL, contextRaw: ctx))
        let j = list?.json ?? [:]
        var methods = XiaomiCloud.verificationMethods(fromIdentityList: j)
        if methods.isEmpty { methods = [.phone, .email] }

        var destinations = [TwoFactorMethod: String]()
        for (method, keys) in [(TwoFactorMethod.phone, ["maskedPhone", "maskPhone", "phone"]),
                               (TwoFactorMethod.email, ["maskedEmail", "maskEmail", "email"])] {
            if let value = keys.lazy.compactMap({ XiaomiCloud.string(j[$0]) }).first { destinations[method] = value }
        }
        verification = Verification(notificationURL: ntfURL, contextRaw: ctx, methods: methods, method: methods[0])
        return TwoFactorChallenge(methods: methods, destinations: destinations, verifyPageURL: ntfURL)
    }

    /// Ask Xiaomi to send the verification code by SMS or email.
    public func sendVerificationCode(method: TwoFactorMethod, captcha: String? = nil) async throws -> SendCodeResult {
        guard var v = verification else { throw CloudError.unexpected("no verification in progress — sign in again") }
        v.method = method
        verification = v
        let endpoint = method == .phone ? "/identity/auth/sendPhoneTicket" : "/identity/auth/sendEmailTicket"
        let url = v.base + endpoint
            + "?_dc=\(currentMillis())&sid=xiaomiio&context=\(v.contextRaw)&mask=0&_locale=en_US"
        let form: [(String, String)] = [
            ("retry", "0"), ("icode", captcha ?? ""), ("_json", "true"), ("ick", cookies.value("ick") ?? ""),
        ]
        let r = try await request("POST", url, form: form, cookies: identityCookies(), followRedirects: false)
        let j = r.json
        let code = XiaomiCloud.int(j?["code"])
        if r.status == 200, code == 0 { return .sent(method) }
        if code == 87001, let cap = XiaomiCloud.string(j?["captchaUrl"]) {
            return .captcha(try await captchaImage(cap))
        }
        return .failed(XiaomiCloud.describe(j, status: r.status))
    }

    /// Submit the code from the SMS/email and finish the sign-in.
    public func verifyCode(_ ticket: String) async throws {
        guard let v = verification else { throw CloudError.unexpected("no verification in progress — sign in again") }
        let code = ticket.trimmingCharacters(in: .whitespacesAndNewlines)
        // The code may have come from Xiaomi's own page, by either method — try the chosen one first.
        let order = [v.method] + v.methods.filter { $0 != v.method }
        var firstError: String?
        var location: String?
        for method in order {
            let endpoint = method == .phone ? "/identity/auth/verifyPhone" : "/identity/auth/verifyEmail"
            let url = v.base + endpoint
                + "?_flag=\(method.rawValue)&_json=true&sid=xiaomiio&context=\(v.contextRaw)&mask=0&_locale=en_US&_dc=\(currentMillis())"
            let form: [(String, String)] = [
                ("_flag", "\(method.rawValue)"), ("ticket", code), ("trust", "true"),
                ("_json", "true"), ("ick", cookies.value("ick") ?? ""),
            ]
            let r = try await request("POST", url, form: form, cookies: identityCookies(), followRedirects: false)
            if let j = r.json {
                switch XiaomiCloud.int(j["code"]) {
                case 0?: location = XiaomiCloud.string(j["location"]) ?? ""
                case 2?: location = ""   // accepted; finish through identity/result/check
                default: if firstError == nil { firstError = XiaomiCloud.describe(j, status: r.status) }
                }
            } else if r.status == 200 || (300..<400).contains(r.status) {
                location = r.header("Location") ?? XiaomiCloud.resultCheckURL(in: r.text) ?? ""
            } else if firstError == nil {
                firstError = "Xiaomi answered HTTP \(r.status)"
            }
            if location != nil { break }
        }
        guard let finish = location else { throw CloudError.rejected(firstError ?? "the code was rejected") }
        try await finishVerifiedLogin(location: finish, verification: v)
    }

    static func resultCheckURL(in text: String) -> String? {
        guard let start = text.range(of: "https://account.xiaomi.com/identity/result/check?") else { return nil }
        let tail = text[start.lowerBound...]
        let end = tail.firstIndex(where: { $0 == "\"" || $0 == "'" || $0 == "<" || $0.isWhitespace }) ?? tail.endIndex
        return String(tail[..<end])
    }

    private func finishVerifiedLogin(location: String, verification v: Verification) async throws {
        let first = location.isEmpty
            ? v.base + "/identity/result/check?sid=xiaomiio&context=\(v.contextRaw)&_locale=en_US"
            : location
        var r = try await request("GET", first)
        var pragmas = r.pragmas
        // Auth2/end sometimes answers with an HTML "Tips" page first and redirects on the next call.
        if r.status == 200, r.url.path.contains("serviceLoginAuth2/end"), r.text.contains("Xiaomi Account - Tips") {
            r = try await request("GET", r.url.absoluteString)
            pragmas += r.pragmas
        }
        // "Confirm your phone number" interstitial — skip it.
        if r.url.path.hasPrefix("/fe/"), let skip = XiaomiCloud.queryValue(r.url, "skipUrl") {
            r = try await request("GET", skip)
            pragmas += r.pragmas
        }
        verification = nil
        let pragmaSecurity = pragmas.compactMap { XiaomiCloud.ssecurity(fromPragma: $0) }.last

        // The device is trusted now, so a fresh serviceLogin hands out ssecurity + the STS location.
        if let r1 = try? await request("GET", XiaomiCloud.accountBase + "/pass/serviceLogin?sid=xiaomiio&_json=true"),
           let j1 = r1.json, let sec = XiaomiCloud.string(j1["ssecurity"]), sec.count > 4,
           let loc = XiaomiCloud.string(j1["location"]) {
            ssecurity = sec
            userId = XiaomiCloud.string(j1["userId"]) ?? cookies.value("userId") ?? userId
            try await fetchServiceToken(location: loc)
            return
        }
        // Fallback (token_extractor.py): ssecurity from Auth2/end's extension-pragma, token from the STS cookie.
        if let sec = pragmaSecurity { ssecurity = sec }
        if let token = cookies.value("serviceToken") { serviceToken = token }
        if userId == nil { userId = cookies.value("userId") }
        guard isLoggedIn else {
            throw CloudError.badResponse("the code was accepted but Xiaomi did not finish the sign-in — try again or use the QR code")
        }
    }

    // MARK: - QR login

    public struct QrLogin: Equatable {
        public let imageURL: String
        public let loginURL: String
        public let longPollURL: String
        /// Seconds the QR stays valid.
        public let timeout: Int
    }

    public func qrStart() async throws -> QrLogin {
        resetLoginState()
        let url = XiaomiCloud.accountBase + "/longPolling/loginUrl?_qrsize=480&qs=%3Fsid%3Dxiaomiio%26_json%3Dtrue&callback=https%3A%2F%2Fsts.api.io.mi.com%2Fsts&_hasLogo=false&sid=xiaomiio&serviceParam=&_locale=en_GB&_dc=\(currentMillis())"
        let r = try await request("GET", url)
        guard r.status == 200, let j = r.json,
              let qr = XiaomiCloud.string(j["qr"]), let loginUrl = XiaomiCloud.string(j["loginUrl"]),
              let lp = XiaomiCloud.string(j["lp"]) else {
            throw CloudError.badResponse("could not start QR login")
        }
        // Xiaomi sends the timeout in ms; keep the window sane whatever the unit.
        let raw = XiaomiCloud.int(j["timeout"]) ?? 180_000
        let seconds = min(600, max(60, raw > 10_000 ? raw / 1000 : raw))
        return QrLogin(imageURL: qr, loginURL: loginUrl, longPollURL: lp, timeout: seconds)
    }

    public func qrImageData(_ imageURL: String) async throws -> Data {
        let r = try await request("GET", imageURL)
        guard r.status == 200 else { throw CloudError.http(r.status) }
        return r.data
    }

    /// Long-poll until the QR is scanned and confirmed (or the QR expires). Cancellable.
    public func qrWaitForScan(_ qr: QrLogin) async throws {
        let deadline = Date().addingTimeInterval(Double(qr.timeout))
        while Date() < deadline {
            try Task.checkCancellation()
            let r: Response
            do {
                r = try await request("GET", qr.longPollURL, timeout: 30)
            } catch {
                if error is CancellationError || (error as? URLError)?.code == .cancelled || Task.isCancelled {
                    throw CancellationError()
                }
                try await Task.sleep(nanoseconds: 1_000_000_000)
                continue
            }
            if r.status == 200, let j = r.json, let sec = XiaomiCloud.string(j["ssecurity"]) {
                ssecurity = sec
                userId = XiaomiCloud.string(j["userId"])
                guard let location = XiaomiCloud.string(j["location"]) else { throw CloudError.badResponse("no location after scan") }
                try await fetchServiceToken(location: location)
                return
            }
            try await Task.sleep(nanoseconds: 500_000_000)
        }
        throw CloudError.unexpected("the QR code expired before it was scanned — make a new one")
    }

    // MARK: - Device list + LTMK

    public struct CloudDevice: Identifiable, Hashable {
        public var id: String { did }
        public let name: String
        public let model: String?
        public let did: String
        public let mac: String?
        public let country: String

        public var isScooter: Bool { (model ?? "").lowercased().contains("scooter") }
    }

    private func getHomes(_ country: String) async throws -> [String: Any]? {
        try await executeApiCallEncrypted(XiaomiCloud.apiURL(country) + "/v2/homeroom/gethome",
                                          dataJson: "{\"fg\": true, \"fetch_share\": true, \"fetch_share_dev\": true, \"limit\": 300, \"app_ver\": 7}")
    }

    private func getDevices(_ country: String, homeId: String, ownerId: String) async throws -> [String: Any]? {
        try await executeApiCallEncrypted(XiaomiCloud.apiURL(country) + "/v2/home/home_device_list",
                                          dataJson: "{\"home_owner\": \(ownerId),\"home_id\": \(homeId),  \"limit\": 200,  \"get_split_device\": true, \"support_smart_home\": true}")
    }

    /// Enumerate account devices across homes/servers (first server that has devices wins).
    public func listDevices() async throws -> [CloudDevice] {
        guard isLoggedIn else { throw CloudError.notLoggedIn }
        var devices = [CloudDevice]()
        var seen = Set<String>()
        for country in XiaomiCloud.servers {
            guard let homesResp = try? await getHomes(country) else { continue }
            if let code = XiaomiCloud.int(homesResp["code"]), code != 0 { continue }
            let result = homesResp["result"] as? [String: Any] ?? [:]
            let homelist = (result["homelist"] as? [[String: Any]]) ?? (result["homeList"] as? [[String: Any]]) ?? []
            for home in homelist {
                guard let homeId = XiaomiCloud.string(home["id"] ?? home["home_id"]) else { continue }
                let ownerId = XiaomiCloud.string(home["uid"]) ?? (userId ?? "")
                guard let devResp = try? await getDevices(country, homeId: homeId, ownerId: ownerId) else { continue }
                if let code = XiaomiCloud.int(devResp["code"]), code != 0 { continue }
                let dresult = devResp["result"] as? [String: Any] ?? [:]
                let list = (dresult["device_info"] as? [[String: Any]]) ?? (dresult["list"] as? [[String: Any]]) ?? (dresult["devices"] as? [[String: Any]]) ?? []
                for dv in list {
                    guard let did = XiaomiCloud.string(dv["did"]), !seen.contains(did) else { continue }
                    seen.insert(did)
                    let macRaw = (dv["mac"] ?? dv["bt_mac"] ?? dv["bleMac"] ?? dv["bt_mac_str"]) as? String
                    devices.append(CloudDevice(
                        name: (dv["name"] as? String) ?? (dv["model"] as? String) ?? did,
                        model: dv["model"] as? String,
                        did: did,
                        mac: macRaw?.uppercased(),
                        country: country))
                }
            }
            if !devices.isEmpty { break }
        }
        return devices
    }

    /// Fetch the 32-byte LTMK for a device. Throws `.pinRequired` if the key is
    /// PIN-encrypted (encrypt_type==1) and no pincode was supplied.
    public func fetchLtmk(did: String, country: String, pincode: String? = nil) async throws -> [UInt8] {
        guard isLoggedIn else { throw CloudError.notLoggedIn }
        let url = XiaomiCloud.apiURL(country) + "/share/askbluetoothkey"
        let dataJson = "{\"type\": \"own\", \"did\": \"\(did)\", \"keyid\": 0}"
        guard let resp = try await executeApiCallEncrypted(url, dataJson: dataJson) else {
            throw CloudError.cloudRejected(nil)
        }
        if let code = XiaomiCloud.int(resp["code"]), code != 0 { throw CloudError.cloudRejected(code) }
        let result = resp["result"] as? [String: Any] ?? [:]
        guard let keyHex = result["key"] as? String else { throw CloudError.badResponse("cloud returned no key") }
        let encryptType = XiaomiCloud.int(result["encrypt_type"]) ?? 0

        let ltmk: [UInt8]
        if encryptType == 0 {
            guard let bytes = Bytes.fromHex(keyHex) else { throw CloudError.badResponse("bad key hex") }
            ltmk = bytes
        } else if encryptType == 1 {
            guard let pin = pincode else { throw CloudError.pinRequired }
            guard let ct = Bytes.fromHex(keyHex) else { throw CloudError.badResponse("bad key hex") }
            let aesKey = [UInt8](Insecure.MD5.hash(data: Data(pin.utf8)))
            ltmk = AES128(key: aesKey).cbcDecryptNoPadding(ct, iv: XiaomiCloud.ltmkIV)
        } else {
            throw CloudError.unexpected("unknown encrypt_type=\(encryptType)")
        }
        guard ltmk.count == 32 else { throw CloudError.badResponse("unexpected LTMK length: \(ltmk.count) bytes (32 expected)") }
        return ltmk
    }
}
