import Crypto
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Xiaomi Cloud connector — Swift port of `tools/xct/token_extractor.py` (password +
/// QR login, RC4+signature request encryption) and `webui/micloud_ltmk.py`
/// (`askbluetoothkey` -> LTMK). The signing primitives are pure static functions so
/// they can be unit-tested; the networking is async.
public final class XiaomiCloud {
    public static let servers = ["cn", "de", "us", "ru", "tw", "sg", "in", "i2"]
    /// Fixed IV baked into the Mi Home APK for PIN-encrypted shared keys.
    public static let ltmkIV: [UInt8] = Bytes.fromHex("7aa4c68c590d4031b980d98b41023800")!

    public private(set) var agent: String
    public private(set) var deviceId: String
    public var ssecurity: String?
    public var serviceToken: String?
    public var userId: String?

    private let session: URLSession
    private let cookieStorage: HTTPCookieStorage

    // password-login scratch
    private var sign: String?
    private var twoFactorContext: String?

    public init() {
        agent = XiaomiCloud.generateAgent()
        deviceId = XiaomiCloud.generateDeviceId()
        let config = URLSessionConfiguration.ephemeral
        let store = HTTPCookieStorage()
        config.httpCookieStorage = store
        config.httpCookieAcceptPolicy = .always
        config.httpShouldSetCookies = true
        cookieStorage = store
        session = URLSession(configuration: config)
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

    // MARK: - Errors

    public enum CloudError: Error, CustomStringConvertible {
        case notLoggedIn
        case http(Int)
        case badResponse(String)
        case invalidCredentials
        case captchaRequired(String)
        case twoFactorRequired
        case cloudRejected(Int?)
        case pinRequired
        case unexpected(String)
        public var description: String {
            switch self {
            case .notLoggedIn: return "no active Mi Cloud session — log in first"
            case .http(let c): return "HTTP \(c)"
            case .badResponse(let s): return "unexpected cloud response: \(s)"
            case .invalidCredentials: return "invalid username or password"
            case .captchaRequired: return "captcha verification required"
            case .twoFactorRequired: return "two-factor verification required"
            case .cloudRejected(let c): return "cloud refused (code=\(c.map(String.init) ?? "?"))"
            case .pinRequired: return "a sharing PIN is required to decrypt this key"
            case .unexpected(let s): return s
            }
        }
    }

    // MARK: - Networking helpers

    private func get(_ urlString: String, cookieHeader: String? = nil, handleCookies: Bool = true, timeout: TimeInterval = 15) async throws -> (Data, HTTPURLResponse) {
        guard let url = URL(string: urlString) else { throw CloudError.unexpected("bad URL") }
        var req = URLRequest(url: url, timeoutInterval: timeout)
        req.httpMethod = "GET"
        req.setValue(agent, forHTTPHeaderField: "User-Agent")
        req.httpShouldHandleCookies = handleCookies
        if let cookieHeader = cookieHeader { req.setValue(cookieHeader, forHTTPHeaderField: "Cookie") }
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw CloudError.badResponse("no HTTP response") }
        return (data, http)
    }

    private func postForm(_ urlString: String, fields: [(String, String)], cookieHeader: String? = nil, handleCookies: Bool = true, timeout: TimeInterval = 15) async throws -> (Data, HTTPURLResponse) {
        guard let url = URL(string: urlString) else { throw CloudError.unexpected("bad URL") }
        var req = URLRequest(url: url, timeoutInterval: timeout)
        req.httpMethod = "POST"
        req.setValue(agent, forHTTPHeaderField: "User-Agent")
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpShouldHandleCookies = handleCookies
        if let cookieHeader = cookieHeader { req.setValue(cookieHeader, forHTTPHeaderField: "Cookie") }
        req.httpBody = Data(formEncode(fields).utf8)
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw CloudError.badResponse("no HTTP response") }
        return (data, http)
    }

    private func formEncode(_ fields: [(String, String)]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return fields.map { k, v in
            let ek = k.addingPercentEncoding(withAllowedCharacters: allowed) ?? k
            let ev = v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
            return "\(ek)=\(ev)"
        }.joined(separator: "&")
    }

    private static func jsonStripStart(_ data: Data) -> [String: Any]? {
        guard var text = String(data: data, encoding: .utf8) else { return nil }
        text = text.replacingOccurrences(of: "&&&START&&&", with: "")
        guard let d = text.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return obj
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

        let cookie = "userId=\(userId); yetAnotherServiceToken=\(serviceToken); serviceToken=\(serviceToken); locale=en_GB; timezone=GMT+02:00; is_daylight=1; dst_offset=3600000; channel=MI_APP_STORE"
        let (data, http) = try await postForm(urlString, fields: fields, cookieHeader: cookie, handleCookies: false)
        guard http.statusCode == 200 else { throw CloudError.http(http.statusCode) }
        let text = String(data: data, encoding: .utf8) ?? ""
        guard let decrypted = XiaomiCloud.decryptRc4Body(signedNonceB64: signedNonceB64, base64Body: text) else { return nil }
        return try? JSONSerialization.jsonObject(with: decrypted) as? [String: Any]
    }

    // MARK: - Password login

    public func loginPassword(username: String, password: String) async throws {
        seedLoginCookies(username: username)

        // step 1
        let (d1, r1) = try await get("https://account.xiaomi.com/pass/serviceLogin?sid=xiaomiio&_json=true",
                                     cookieHeader: "userId=\(username)")
        guard r1.statusCode == 200, let j1 = XiaomiCloud.jsonStripStart(d1) else { throw CloudError.http(r1.statusCode) }
        if let s = j1["_sign"] as? String {
            sign = s
        } else if let sec = j1["ssecurity"] as? String {
            ssecurity = sec
            userId = (j1["userId"]).map { "\($0)" }
        } else {
            throw CloudError.invalidCredentials
        }

        // step 2
        let hash = Insecure.MD5.hash(data: Data(password.utf8)).map { String(format: "%02X", $0) }.joined()
        let fields: [(String, String)] = [
            ("sid", "xiaomiio"), ("hash", hash),
            ("callback", "https://sts.api.io.mi.com/sts"),
            ("qs", "%3Fsid%3Dxiaomiio%26_json%3Dtrue"),
            ("user", username), ("_sign", sign ?? ""), ("_json", "true"),
        ]
        let (d2, r2) = try await postForm("https://account.xiaomi.com/pass/serviceLoginAuth2", fields: fields)
        guard r2.statusCode == 200, let j2 = XiaomiCloud.jsonStripStart(d2) else { throw CloudError.http(r2.statusCode) }

        if let captcha = j2["captchaUrl"] as? String { throw CloudError.captchaRequired(captcha) }

        if let sec = j2["ssecurity"] as? String, sec.count > 4 {
            ssecurity = sec
            userId = (j2["userId"]).map { "\($0)" } ?? userId
            guard let location = j2["location"] as? String else { throw CloudError.badResponse("no location") }
            try await fetchServiceToken(location: location)
            return
        }

        if let notif = j2["notificationUrl"] as? String {
            try await begin2FA(notificationUrl: notif)
            throw CloudError.twoFactorRequired
        }
        throw CloudError.invalidCredentials
    }

    private func seedLoginCookies(username: String) {
        for domain in [".mi.com", ".xiaomi.com", "account.xiaomi.com"] {
            for (name, value) in [("sdkVersion", "accountsdk-18.8.15"), ("deviceId", deviceId)] {
                if let c = HTTPCookie(properties: [.domain: domain, .path: "/", .name: name, .value: value]) {
                    cookieStorage.setCookie(c)
                }
            }
        }
    }

    private func fetchServiceToken(location: String) async throws {
        let (_, r) = try await get(location)
        guard r.statusCode == 200 else { throw CloudError.http(r.statusCode) }
        if let token = cookieStorage.cookies?.first(where: { $0.name == "serviceToken" })?.value {
            serviceToken = token
        } else {
            throw CloudError.badResponse("serviceToken cookie not found")
        }
    }

    // MARK: - 2FA email flow (best-effort port of do_2fa_email_flow)

    private func begin2FA(notificationUrl: String) async throws {
        _ = try? await get(notificationUrl)
        if let comps = URLComponents(string: notificationUrl),
           let ctx = comps.queryItems?.first(where: { $0.name == "context" })?.value {
            twoFactorContext = ctx
            _ = try? await get("https://account.xiaomi.com/identity/list?sid=xiaomiio&context=\(ctx)&_locale=en_US")
            _ = try? await postForm("https://account.xiaomi.com/identity/auth/sendEmailTicket?sid=xiaomiio&context=\(ctx)&_locale=en_US",
                                    fields: [("retry", "0"), ("icode", ""), ("_json", "true")])
        }
    }

    /// Submit the emailed 2FA code to finish a password login that required it.
    public func submitEmail2FA(code: String) async throws {
        guard let ctx = twoFactorContext else { throw CloudError.unexpected("no 2FA in progress") }
        let (d, r) = try await postForm("https://account.xiaomi.com/identity/auth/verifyEmail?_flag=8&sid=xiaomiio&context=\(ctx)&_locale=en_US",
                                        fields: [("_flag", "8"), ("ticket", code), ("trust", "true"), ("_json", "true")])
        guard r.statusCode == 200 else { throw CloudError.http(r.statusCode) }
        var finishLoc = (XiaomiCloud.jsonStripStart(d)?["location"] as? String)
        if finishLoc == nil {
            let (_, rc) = try await get("https://account.xiaomi.com/identity/result/check?sid=xiaomiio&context=\(ctx)&_locale=en_US")
            finishLoc = rc.value(forHTTPHeaderField: "Location")
        }
        guard let loc = finishLoc else { throw CloudError.badResponse("no finish location after 2FA") }
        let (d2, _) = try await get(loc)
        // ssecurity arrives in the extension-pragma header on the Auth2/end hop; the
        // service token then lands as a cookie once we follow to STS.
        if ssecurity == nil, let text = String(data: d2, encoding: .utf8),
           let range = text.range(of: "\"ssecurity\":\"") {
            let rest = text[range.upperBound...]
            if let end = rest.firstIndex(of: "\"") { ssecurity = String(rest[rest.startIndex..<end]) }
        }
        if let token = cookieStorage.cookies?.first(where: { $0.name == "serviceToken" })?.value { serviceToken = token }
        if let uid = cookieStorage.cookies?.first(where: { $0.name == "userId" })?.value { userId = userId ?? uid }
        guard isLoggedIn else { throw CloudError.badResponse("2FA did not complete login") }
    }

    // MARK: - QR login

    public struct QrLogin { public let imageURL: String; public let loginURL: String; public let longPollURL: String; public let timeout: Int }

    public func qrStart() async throws -> QrLogin {
        let millis = currentMillis()
        let url = "https://account.xiaomi.com/longPolling/loginUrl?_qrsize=480&qs=%3Fsid%3Dxiaomiio%26_json%3Dtrue&callback=https%3A%2F%2Fsts.api.io.mi.com%2Fsts&_hasLogo=false&sid=xiaomiio&serviceParam=&_locale=en_GB&_dc=\(millis)"
        let (d, r) = try await get(url)
        guard r.statusCode == 200, let j = XiaomiCloud.jsonStripStart(d),
              let qr = j["qr"] as? String, let loginUrl = j["loginUrl"] as? String, let lp = j["lp"] as? String else {
            throw CloudError.badResponse("could not start QR login")
        }
        let timeout = (j["timeout"] as? Int) ?? 180000
        return QrLogin(imageURL: qr, loginURL: loginUrl, longPollURL: lp, timeout: timeout)
    }

    public func qrImageData(_ imageURL: String) async throws -> Data {
        let (d, r) = try await get(imageURL)
        guard r.statusCode == 200 else { throw CloudError.http(r.statusCode) }
        return d
    }

    /// Long-poll until the QR is scanned and confirmed (or overall deadline passes).
    public func qrWaitForScan(_ qr: QrLogin) async throws {
        let deadline = Date().addingTimeInterval(Double(qr.timeout) / 1000.0)
        while Date() < deadline {
            let (d, r): (Data, HTTPURLResponse)
            do {
                (d, r) = try await get(qr.longPollURL, timeout: 20)
            } catch { continue }
            if r.statusCode == 200, let j = XiaomiCloud.jsonStripStart(d), let sec = j["ssecurity"] as? String {
                ssecurity = sec
                userId = (j["userId"]).map { "\($0)" }
                guard let location = j["location"] as? String else { throw CloudError.badResponse("no location after scan") }
                try await fetchServiceToken(location: location)
                return
            }
        }
        throw CloudError.unexpected("QR login timed out before it was scanned")
    }

    // MARK: - Device list + LTMK

    public struct CloudDevice: Identifiable, Hashable {
        public var id: String { did }
        public let name: String
        public let model: String?
        public let did: String
        public let mac: String?
        public let country: String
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
            if let code = homesResp["code"] as? Int, code != 0 { continue }
            let result = homesResp["result"] as? [String: Any] ?? [:]
            let homelist = (result["homelist"] as? [[String: Any]]) ?? (result["homeList"] as? [[String: Any]]) ?? []
            for home in homelist {
                let homeId = (home["id"] ?? home["home_id"]).map { "\($0)" }
                let ownerId = (home["uid"]).map { "\($0)" } ?? (userId ?? "")
                guard let homeId = homeId else { continue }
                guard let devResp = try? await getDevices(country, homeId: homeId, ownerId: ownerId) else { continue }
                if let code = devResp["code"] as? Int, code != 0 { continue }
                let dresult = devResp["result"] as? [String: Any] ?? [:]
                let list = (dresult["device_info"] as? [[String: Any]]) ?? (dresult["list"] as? [[String: Any]]) ?? (dresult["devices"] as? [[String: Any]]) ?? []
                for dv in list {
                    guard let did = (dv["did"]).map({ "\($0)" }), !seen.contains(did) else { continue }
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
        if let code = resp["code"] as? Int, code != 0 { throw CloudError.cloudRejected(code) }
        let result = resp["result"] as? [String: Any] ?? [:]
        guard let keyHex = result["key"] as? String else { throw CloudError.badResponse("cloud returned no key") }
        let encryptType = (result["encrypt_type"] as? Int) ?? 0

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
