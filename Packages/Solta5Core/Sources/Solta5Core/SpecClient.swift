import Foundation

/// GET/SET over the session-encrypted spec channel — port of `specTxn` / `specGet`
/// / `specSet` in `mobile/pwa/js/spec.js`. Holds the running app counter.
public final class SpecClient {
    public let transport: Transport
    public let sk: [UInt8]
    public private(set) var appCounter: UInt32 = 0

    public init(transport: Transport, sessionKey: [UInt8]) {
        self.transport = transport
        self.sk = sessionKey
    }

    public struct SetResult { public let ok: Bool; public let status: Int? }

    /// One GET/SET transaction. One attempt, no retries (do not spam the device).
    func transaction(frame: [UInt8], counter: UInt32, timeoutMs: Int = 8000, frameSize: Int = 18) async throws -> [UInt8]? {
        let payload = Spec.encApp(sk: sk, counter: counter, frame: frame)
        var frames = [[UInt8]]()
        var i = 0
        while i < payload.count {
            frames.append(Array(payload[i..<min(i + frameSize, payload.count)]))
            i += frameSize
        }
        if frames.isEmpty { frames.append([]) }

        transport.clearRx()
        var ctr: [UInt8] = [0, 0, 0x00, UInt8(Spec.specChannel & 0xff)]
        ctr.append(contentsOf: Bytes.u16le(frames.count))
        try await transport.write(Spec.chWrite, ctr)

        func sendSeq(_ n: Int) async throws {
            if n >= 1 && n <= frames.count {
                try await transport.write(Spec.chWrite, Bytes.u16le(n) + frames[n - 1])
            }
        }

        let deadline = Date().addingTimeInterval(Double(timeoutMs) / 1000.0)
        var sentAll = false
        while Date() < deadline {
            let remaining = max(0, Int(deadline.timeIntervalSinceNow * 1000))
            guard let (s, b) = await transport.receive(timeoutMs: remaining) else { break }

            if b.count >= 3 && b[0] == 0 && b[1] == 0 && b[2] == 0x01 {
                let st: Int? = b.count > 3 ? Int(b[3]) : nil
                if st == 0x01 && !sentAll {
                    sentAll = true
                    for n in 1...frames.count {
                        try await sendSeq(n)
                        try? await Task.sleep(nanoseconds: 30 * 1_000_000)
                    }
                } else if st == 0x05 {
                    var j = 4
                    while j + 1 < b.count {
                        try await sendSeq(Bytes.readU16le(b, j))
                        try? await Task.sleep(nanoseconds: 30 * 1_000_000)
                        j += 2
                    }
                }
                continue
            }

            if b.count >= 6 && b[0] == 0 && b[1] == 0 && b[2] == 0x00 && s == Spec.chNotify {
                return try await collectDeviceMessage(header: b)
            }
        }
        return nil
    }

    /// Collect a device CTR→frames message (ACKing as required) and decrypt it with
    /// the device's own counter. Shared by request replies and unsolicited pushes.
    private func collectDeviceMessage(header b: [UInt8]) async throws -> [UInt8]? {
        let fc = Bytes.readU16le(b, 4)
        try await transport.write(Spec.chNotify, [0, 0, 0x01, 0x01]) // ready to receive
        var parts = [Int: [UInt8]]()
        let rdl = Date().addingTimeInterval(6.0)
        while parts.count < fc && Date() < rdl {
            let rem2 = max(0, Int(rdl.timeIntervalSinceNow * 1000))
            guard let (s2, b2) = await transport.receive(timeoutMs: rem2) else { break }
            if s2 == Spec.chNotify && b2.count >= 2 {
                let seq = Bytes.readU16le(b2, 0)
                if seq >= 1 && seq <= fc { parts[seq] = Array(b2[2...]) }
            }
        }
        try await transport.write(Spec.chNotify, [0, 0, 0x01, 0x00]) // received
        if parts.count != fc { return nil }
        var payload2 = [UInt8]()
        for k in parts.keys.sorted() { payload2.append(contentsOf: parts[k]!) }
        guard payload2.count >= 2 else { return nil }
        let devCnt = Bytes.readU16le(payload2, 0)
        return Spec.decDev(sk: sk, counter: UInt32(devCnt), ciphertext: Array(payload2[2...]))
    }

    /// Wait for an unsolicited device push on the notify channel (no request sent) and
    /// return the properties it carries. Uses the device's counter, so it never touches
    /// `appCounter` — safe to call between GET/SET transactions.
    public func receivePush(timeoutMs: Int) async throws -> [Spec.ParsedObject] {
        let deadline = Date().addingTimeInterval(Double(timeoutMs) / 1000.0)
        while Date() < deadline {
            let rem = max(0, Int(deadline.timeIntervalSinceNow * 1000))
            guard let (s, b) = await transport.receive(timeoutMs: rem) else { break }
            if b.count >= 6 && b[0] == 0 && b[1] == 0 && b[2] == 0x00 && s == Spec.chNotify {
                guard let pt = try await collectDeviceMessage(header: b) else { return [] }
                return Spec.parsePayload(pt).objects
            }
        }
        return []
    }

    /// Read one property (the device serves only the first object in a request).
    public func get(siid: Int, piid: Int, typeCode: Int = 0, tid: Int = 1, timeoutMs: Int = 8000) async throws -> Spec.ParsedObject? {
        let frame = Spec.buildFrame([Spec.Request(siid: siid, piid: piid, typeCode: typeCode)], tid: tid, op: 2)
        let cnt = appCounter
        let pt = try await transaction(frame: frame, counter: cnt, timeoutMs: timeoutMs)
        appCounter &+= 1
        guard let pt = pt else { return nil }
        let (objects, _) = Spec.parsePayload(pt)
        return objects.first(where: { $0.siid == siid && $0.piid == piid }) ?? objects.first
    }

    /// Write one property (op=0).
    public func set(siid: Int, piid: Int, typeCode: Int, value: [UInt8], tid: Int = 1, timeoutMs: Int = 8000) async throws -> SetResult {
        let frame = Spec.buildFrame([Spec.Request(siid: siid, piid: piid, typeCode: typeCode, value: value)], tid: tid, op: 0)
        let cnt = appCounter
        let pt = try await transaction(frame: frame, counter: cnt, timeoutMs: timeoutMs)
        appCounter &+= 1
        guard let pt = pt else { return SetResult(ok: false, status: nil) }
        let (objects, _) = Spec.parseSetResponse(pt)
        guard let obj = objects.first(where: { $0.siid == siid && $0.piid == piid }) ?? objects.first else {
            return SetResult(ok: false, status: nil)
        }
        return SetResult(ok: obj.status == 0, status: obj.status)
    }

    /// Invoke an action (op=5). The aiid rides in the piid field; `args` are optional
    /// in-params. No scooter actions are confirmed on this model — developer use only.
    public func action(siid: Int, aiid: Int, args: [UInt8] = [], tid: Int = 1, timeoutMs: Int = 8000) async throws -> SetResult {
        let req = Spec.Request(siid: siid, piid: aiid, typeCode: 0, value: args.isEmpty ? nil : args)
        let frame = Spec.buildFrame([req], tid: tid, op: 5)
        let cnt = appCounter
        let pt = try await transaction(frame: frame, counter: cnt, timeoutMs: timeoutMs)
        appCounter &+= 1
        guard let pt = pt else { return SetResult(ok: false, status: nil) }
        let (objects, _) = Spec.parseSetResponse(pt)
        guard let obj = objects.first else { return SetResult(ok: false, status: nil) }
        return SetResult(ok: obj.status == 0, status: obj.status)
    }
}
