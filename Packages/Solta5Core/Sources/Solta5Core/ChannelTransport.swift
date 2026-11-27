import Foundation

/// Abstraction over the FE95 GATT link so the channel/login/spec logic is testable
/// without CoreBluetooth. The app layer implements this with a real CBPeripheral;
/// tests implement it with a scripted fake device.
public protocol ChannelLink: AnyObject {
    func write(sid: UInt16, data: [UInt8], withResponse: Bool) async throws
    func readValue(sid: UInt16) async throws -> [UInt8]
    /// Next inbound notification, or nil if `timeoutMs` elapses with none.
    func nextNotification(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])?
    func clearRx()
}

public enum Ch {
    public static let control: UInt16 = 0x0010
    public static let login: UInt16 = 0x0016
    public static let mcu: UInt16 = 0x001c
    public static let write: UInt16 = 0x001a
    public static let notify: UInt16 = 0x001b
}

private enum Pkt {
    static let a4: UInt8 = 0xa4
    static let ctr: UInt8 = 0
    static let ack: UInt8 = 1
    static let single: UInt8 = 2
    static let singleAck: UInt8 = 3
    static let mng: UInt8 = 4
    static let mngAck: UInt8 = 5
}

public struct TransportError: Error { public let message: String }

/// Channel protocol over the link — port of the `Transport` class in `transport.js`.
public final class Transport {
    public let link: ChannelLink
    public var dmtu = 242
    public var pkgNum = 6
    public var lastCtrl: [UInt8]?
    public var onLog: ((String) -> Void)?

    public init(link: ChannelLink) { self.link = link }

    private func log(_ msg: String) { onLog?(msg) }

    private static func remainingMs(until deadline: Date) -> Int {
        max(0, Int(deadline.timeIntervalSinceNow * 1000))
    }

    private static func sleep(ms: Int) async {
        try? await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
    }

    public func clearRx() { link.clearRx() }

    public func write(_ sid: UInt16, _ data: [UInt8], withResponse: Bool = false) async throws {
        try await link.write(sid: sid, data: data, withResponse: withResponse)
    }

    public func readGatt(_ sid: UInt16) async throws -> [UInt8] {
        try await link.readValue(sid: sid)
    }

    /// Pull one notification, tracking the last CH_CONTROL packet (login result).
    private func pull(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
        guard let item = await link.nextNotification(timeoutMs: timeoutMs) else { return nil }
        if item.sid == Ch.control { lastCtrl = item.bytes }
        return item
    }

    /// Public single-packet pull (used by the spec transaction loop).
    public func receive(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
        await pull(timeoutMs: timeoutMs)
    }

    /// Return as soon as the device sends a terminal control response, including one
    /// already observed while the channel was acknowledging the preceding write.
    func waitForControlResponse(_ codes: Set<UInt8>, timeoutMs: Int) async -> [UInt8]? {
        let deadline = ProcessInfo.processInfo.systemUptime + Double(timeoutMs) / 1000
        while !Task.isCancelled {
            if let response = lastCtrl, let code = response.first, codes.contains(code) { return response }
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            guard remaining > 0, await pull(timeoutMs: Int((remaining * 1000).rounded(.up))) != nil else { return nil }
        }
        return nil
    }

    /// Collect notifications until a silence window of `timeoutMs`.
    @discardableResult
    public func drain(timeoutMs: Int = 2500) async -> [(sid: UInt16, bytes: [UInt8])] {
        var out = [(sid: UInt16, bytes: [UInt8])]()
        while let item = await pull(timeoutMs: timeoutMs) { out.append(item) }
        return out
    }

    /// Query the BLE chip's info channel (0x001c) — chip model, BLE/MCU firmware,
    /// protocol version. Needs no login. Writes one opcode byte and returns the reply
    /// payload, or nil on timeout or an error reply (first byte 0xff). Call it only
    /// when nothing else is consuming the rx stream (e.g. before login starts).
    public func infoQuery(_ op: UInt8, timeoutMs: Int = 1500) async throws -> [UInt8]? {
        clearRx()
        try await write(Ch.mcu, [op])
        let deadline = Date().addingTimeInterval(Double(timeoutMs) / 1000.0)
        while Date() < deadline {
            guard let (s, b) = await receive(timeoutMs: Transport.remainingMs(until: deadline)) else { break }
            if s == Ch.mcu {
                if let f = b.first, f == 0xff { return nil }
                return b
            }
        }
        return nil
    }

    public func a4Handshake() async throws -> Bool {
        clearRx()
        try await write(Ch.control, [Pkt.a4])
        // Wait out the full silence window: the RTL8762C needs this settling time
        // after the MNG exchange before the stage-A pubkey exchange works reliably.
        // (A v1.4 attempt to return early here broke the secure login on-device.)
        let got = await drain(timeoutMs: 3000)
        for (s, b) in got where s == Ch.login && b.count >= 6 && b[0] == 0 && b[1] == 0 && b[2] == Pkt.mng {
            pkgNum = Int(b[4])
            dmtu = Int(b[5])
            let ack: [UInt8] = [0, 0, Pkt.mngAck, b[3], UInt8(pkgNum), UInt8(dmtu)]
            try await write(Ch.login, ack)
            await drain(timeoutMs: 1000)
            return true
        }
        log("[!] MNG not received")
        return false
    }

    public func waitAckFull(timeoutMs: Int, charSid: UInt16 = Ch.login) async -> (status: Int?, seqs: [Int]) {
        let deadline = Date().addingTimeInterval(Double(timeoutMs) / 1000.0)
        while Date() < deadline {
            guard let (s, b) = await pull(timeoutMs: Transport.remainingMs(until: deadline)) else { return (nil, []) }
            if s == charSid && b.count >= 4 && b[0] == 0 && b[1] == 0 && b[2] == Pkt.ack {
                let status = Int(b[3])
                var seqs = [Int]()
                var i = 4
                while i + 1 < b.count { seqs.append(Bytes.readU16le(b, i)); i += 2 }
                return (status, seqs)
            }
        }
        return (nil, [])
    }

    public func waitAckStatus(timeoutMs: Int, charSid: UInt16 = Ch.login) async -> Int? {
        await waitAckFull(timeoutMs: timeoutMs, charSid: charSid).status
    }

    /// Reliable channel send: CTR -> start-ACK -> DATA*fc -> reliable loop. Port of send_stream().
    @discardableResult
    public func sendStream(channel: Int, payload: [UInt8], timeoutMs: Int = 4000,
                           charSid: UInt16 = Ch.login, chunk: Int? = nil, respData: Bool = false) async throws -> Bool {
        let chunkSize = chunk ?? (dmtu - 2)
        var frames = [[UInt8]]()
        var i = 0
        while i < payload.count {
            frames.append(Array(payload[i..<min(i + chunkSize, payload.count)]))
            i += chunkSize
        }
        if frames.isEmpty { frames.append([]) }
        let fc = frames.count

        clearRx()
        var ctr: [UInt8] = [0, 0, Pkt.ctr, UInt8(channel & 0xff)]
        ctr.append(contentsOf: Bytes.u16le(fc))
        try await write(charSid, ctr)
        guard await waitAckStatus(timeoutMs: timeoutMs, charSid: charSid) != nil else {
            log("[!] no start-ACK for CTR")
            return false
        }

        func sendFrames(_ seqs: [Int]) async throws {
            for n in seqs {
                var dp = Bytes.u16le(n)
                dp.append(contentsOf: frames[n - 1])
                try await write(charSid, dp, withResponse: respData)
                if !respData { await Transport.sleep(ms: 20) }
            }
        }

        try await sendFrames(Array(1...fc))

        for _ in 0..<40 {
            let (st, seqs) = await waitAckFull(timeoutMs: timeoutMs, charSid: charSid)
            if st == nil { log("[!] no ACK after DATA"); return false }
            if st == 0x00 { return true }
            if st == 0x05 && !seqs.isEmpty { try await sendFrames(seqs) }
        }
        log("[!] reliable loop did not complete (too many resends)")
        return false
    }

    /// Receive a message (SINGLE or CTR+DATA*fc), with ACKs. Port of recv_message_v2().
    public func recvMessageV2(timeoutMs: Int = 6000, charSids: [UInt16] = [Ch.login]) async throws -> [UInt8]? {
        let ackChar = charSids[0]
        let deadline = Date().addingTimeInterval(Double(timeoutMs) / 1000.0)
        var fc: Int?
        var frames = [Int: [UInt8]]()
        while Date() < deadline {
            guard let (s, b) = await pull(timeoutMs: Transport.remainingMs(until: deadline)) else { break }
            if !charSids.contains(s) || b.count < 3 { continue }
            let seq = Bytes.readU16le(b, 0)
            if seq == 0 {
                let t = b[2]
                if t == Pkt.single && b.count >= 4 {
                    let data = Array(b[4...])
                    try await write(ackChar, [0, 0, Pkt.singleAck, 0])
                    return data
                }
                if t == Pkt.ctr {
                    fc = b.count >= 6 ? Bytes.readU16le(b, 4) : (b.count >= 5 ? Int(b[4]) : 0)
                    try await write(ackChar, [0, 0, Pkt.ack, 1])
                }
            } else {
                frames[seq] = Array(b[2...])
                if let fc = fc, frames.count >= fc {
                    try await write(ackChar, [0, 0, Pkt.ack, 0])
                    break
                }
            }
        }
        if !frames.isEmpty {
            var out = [UInt8]()
            for k in frames.keys.sorted() { out.append(contentsOf: frames[k]!) }
            return out
        }
        return nil
    }
}
