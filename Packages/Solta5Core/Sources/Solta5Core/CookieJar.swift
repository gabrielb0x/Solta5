import Foundation

/// Small in-memory cookie jar for the Xiaomi account flow.
///
/// URLSession's own cookie handling is not used: the login follows redirects by
/// hand (some hops carry headers we need, like `extension-pragma`), and every hop's
/// `Set-Cookie` must be stored before the next request goes out. Matching is
/// deliberately lenient (default path "/", Secure ignored) — every host involved is
/// a Xiaomi HTTPS endpoint.
public final class CookieJar {
    public struct Cookie: Equatable {
        public let name: String
        public let value: String
        /// Lowercased, without a leading dot.
        public let domain: String
        /// true when the cookie had no Domain attribute (sent to that exact host only).
        public let hostOnly: Bool
        public let path: String
    }

    private var cookies: [Cookie] = []
    private let lock = NSLock()

    public init() {}

    public var all: [Cookie] {
        lock.lock(); defer { lock.unlock() }
        return cookies
    }

    public func removeAll() {
        lock.lock(); defer { lock.unlock() }
        cookies.removeAll()
    }

    /// Set a domain cookie by hand (sent to `domain` and all its subdomains).
    public func set(_ name: String, _ value: String, domain: String, path: String = "/") {
        insert(Cookie(name: name, value: value, domain: CookieJar.normalizeDomain(domain), hostOnly: false, path: path))
    }

    /// Store every cookie of a (possibly comma-joined) `Set-Cookie` header received from `url`.
    public func store(setCookieHeader header: String?, from url: URL, now: Date = Date()) {
        guard let header = header, !header.isEmpty else { return }
        for raw in CookieJar.splitSetCookieHeader(header) {
            guard let (cookie, expired) = CookieJar.parse(raw, from: url, now: now) else { continue }
            if expired { remove(cookie) } else { insert(cookie) }
        }
    }

    /// Most recently stored value of a cookie, optionally restricted to cookies `url` would receive.
    public func value(_ name: String, for url: URL? = nil) -> String? {
        let pool = url.map { matching($0) } ?? all
        return pool.last(where: { $0.name == name })?.value
    }

    /// `Cookie` request header for `url`; `extra` pairs override same-named jar cookies.
    public func header(for url: URL, extra: [(String, String)] = []) -> String? {
        let overridden = Set(extra.map { $0.0 })
        var pairs = matching(url)
            .filter { !overridden.contains($0.name) }
            .sorted { $0.path.count > $1.path.count }
            .map { "\($0.name)=\($0.value)" }
        pairs.append(contentsOf: extra.map { "\($0.0)=\($0.1)" })
        return pairs.isEmpty ? nil : pairs.joined(separator: "; ")
    }

    public func matching(_ url: URL) -> [Cookie] {
        let host = (url.host ?? "").lowercased()
        let path = url.path.isEmpty ? "/" : url.path
        return all.filter { c in
            let domainOK = c.hostOnly ? host == c.domain : (host == c.domain || host.hasSuffix("." + c.domain))
            return domainOK && CookieJar.pathMatches(path, c.path)
        }
    }

    // MARK: - Internals

    private func insert(_ cookie: Cookie) {
        lock.lock(); defer { lock.unlock() }
        cookies.removeAll { $0.name == cookie.name && $0.domain == cookie.domain && $0.path == cookie.path }
        cookies.append(cookie)
    }

    private func remove(_ cookie: Cookie) {
        lock.lock(); defer { lock.unlock() }
        cookies.removeAll { $0.name == cookie.name && $0.domain == cookie.domain && $0.path == cookie.path }
    }

    static func normalizeDomain(_ d: String) -> String {
        var s = d.lowercased()
        while s.hasPrefix(".") { s.removeFirst() }
        return s
    }

    static func pathMatches(_ requestPath: String, _ cookiePath: String) -> Bool {
        if cookiePath == "/" || requestPath == cookiePath { return true }
        let prefix = cookiePath.hasSuffix("/") ? cookiePath : cookiePath + "/"
        return requestPath.hasPrefix(prefix)
    }

    /// URLSession joins repeated `Set-Cookie` headers with ", ". A comma starts a new
    /// cookie only when it is followed by `name=`; the comma inside
    /// `Expires=Thu, 01-Jan-1970 …` is followed by a space and digits, so it stays.
    static func splitSetCookieHeader(_ header: String) -> [String] {
        let chars = Array(header)
        var parts = [String]()
        var current = ""
        var i = 0
        while i < chars.count {
            if chars[i] == "," {
                var j = i + 1
                while j < chars.count, chars[j] == " " { j += 1 }
                var k = j
                while k < chars.count, !"=;, ".contains(chars[k]) { k += 1 }
                if k > j, k < chars.count, chars[k] == "=" {
                    parts.append(current)
                    current = ""
                    i = j
                    continue
                }
            }
            current.append(chars[i])
            i += 1
        }
        parts.append(current)
        return parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Parse one `Set-Cookie` value. Returns nil for malformed cookies or a Domain
    /// attribute that does not cover the responding host (RFC 6265 §5.3 step 6).
    static func parse(_ raw: String, from url: URL, now: Date) -> (Cookie, expired: Bool)? {
        let segments = raw.split(separator: ";", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let first = segments.first, let eq = first.firstIndex(of: "=") else { return nil }
        let name = first[..<eq].trimmingCharacters(in: .whitespaces)
        var value = first[first.index(after: eq)...].trimmingCharacters(in: .whitespaces)
        if value.count >= 2, value.hasPrefix("\""), value.hasSuffix("\"") { value = String(value.dropFirst().dropLast()) }
        guard !name.isEmpty else { return nil }

        let host = (url.host ?? "").lowercased()
        var domain = host
        var hostOnly = true
        var path = "/"
        var maxAge: Int?
        var expires: Date?
        for attr in segments.dropFirst() where !attr.isEmpty {
            let kv = attr.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard let key = kv.first?.lowercased() else { continue }
            let val = kv.count > 1 ? kv[1] : ""
            switch key {
            case "domain":
                let d = normalizeDomain(val)
                guard !d.isEmpty else { continue }
                guard host == d || host.hasSuffix("." + d) else { return nil }
                domain = d
                hostOnly = false
            case "path":
                if val.hasPrefix("/") { path = val }
            case "max-age":
                maxAge = Int(val)
            case "expires":
                expires = parseDate(val)
            default:
                break
            }
        }
        let expired: Bool
        if let maxAge = maxAge { expired = maxAge <= 0 } else if let expires = expires { expired = expires < now } else { expired = false }
        return (Cookie(name: name, value: value, domain: domain, hostOnly: hostOnly, path: path), expired)
    }

    private static let dateFormatters: [DateFormatter] = [
        "EEE, dd-MMM-yyyy HH:mm:ss zzz",
        "EEE, dd MMM yyyy HH:mm:ss zzz",
        "EEE, dd-MMM-yy HH:mm:ss zzz",
        "EEEE, dd-MMM-yy HH:mm:ss zzz",
    ].map { fmt in
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "GMT")
        f.dateFormat = fmt
        return f
    }

    static func parseDate(_ s: String) -> Date? {
        for f in dateFormatters {
            if let d = f.date(from: s) { return d }
        }
        return nil
    }
}
