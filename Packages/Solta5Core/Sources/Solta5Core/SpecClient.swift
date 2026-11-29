import Foundation

/// GET/SET over the session-encrypted spec channel — port of `specTxn` / `specGet`
/// / `specSet` in `mobile/pwa/js/spec.js`. Holds the running app counter.
public final class SpecClient {
    public let transport: Transport
    public let sk: [UInt8]
    public private(set) var appCounter: UInt32 = 0
    public var onPush: (@MainActor ([Spec.ParsedObject]) -> Void)?
    private var highestDeviceCounter: UInt32?
    private var receivedDeviceCounters: UInt64 = 0
    private var propertyReadings: [Int: PropertyReading] = [:]
    private var lastPropertyPrune: UInt32 = 0
    private var pendingPackets: [(UInt16, [UInt8])] = []
    private var compactReadLimit: Int
    private var compactReadVerified = false

    /// Supply a nonzero compact read limit only on firmware with verified SINGLE reception.
    public init(transport: Transport, sessionKey: [UInt8], compactReadLimit: Int = 0) {
        self.transport = transport
        self.sk = sessionKey
        self.compactReadLimit = compactReadLimit
    }

    public struct SetResult { public let ok: Bool; public let status: Int? }

    private struct DeviceMessage {
        let bytes: [UInt8]
        let counter: UInt32
    }

    private struct PropertyReading {
        let property: Spec.ParsedObject
        let counter: UInt32
    }

    /// One GET/SET transaction. One attempt, no retries (do not spam the device).
    private func transaction(frame: [UInt8], deadline: TimeInterval, compact: Bool = false,
                             matches: ([UInt8]) -> Bool) async throws -> DeviceMessage? {
        try Task.checkCancellation()
        guard Self.now < deadline else { return nil }
        let payload = Spec.encApp(sk: sk, counter: appCounter, frame: frame)
        appCounter &+= 1
        let frameSize = 18
        var frames = [[UInt8]]()
        let channel = UInt8(Spec.specChannel & 0xff)
        if compact {
            try await transport.write(Spec.chWrite, [0, 0, 0x02, channel] + payload)
        } else {
            for i in stride(from: 0, to: payload.count, by: frameSize) {
                frames.append(Array(payload[i..<min(i + frameSize, payload.count)]))
            }
            try await transport.write(Spec.chWrite, [0, 0, 0x00, channel] + Bytes.u16le(frames.count))
        }

        func sendSeq(_ n: Int) async throws {
            if n >= 1 && n <= frames.count {
                try await transport.write(Spec.chWrite, Bytes.u16le(n) + frames[n - 1])
            }
        }

        var sentAll = compact
        while let (s, b) = await nextPacket(until: deadline) {

            if s == Spec.chWrite && b.count >= 4 && b[0] == 0 && b[1] == 0 && b[2] == 0x01 {
                if b[3] == 0x01 && !sentAll {
                    sentAll = true
                    for n in 1...frames.count {
                        try await sendSeq(n)
                        if n < frames.count { try await Task.sleep(nanoseconds: 30_000_000) }
                    }
                } else if b[3] == 0x05 && !compact && sentAll {
                    var j = 4
                    while j + 1 < b.count {
                        try await sendSeq(Bytes.readU16le(b, j))
                        j += 2
                        if j + 1 < b.count { try await Task.sleep(nanoseconds: 30_000_000) }
                    }
                }
                continue
            }

            if s == Spec.chNotify, let message = try await collectDeviceMessage(header: b, requestDeadline: deadline) {
                if sentAll && message.bytes.count >= 6 && message.bytes[4] != 4 && matches(message.bytes) { return message }
                let properties = reports(in: message)
                if !properties.isEmpty { await onPush?(properties) }
            }
        }
        return nil
    }

    /// Collect a device CTR→frames message (ACKing as required) and decrypt it with
    /// the device's own counter. Shared by request replies and unsolicited pushes.
    private func collectDeviceMessage(header b: [UInt8], requestDeadline: TimeInterval? = nil) async throws -> DeviceMessage? {
        try Task.checkCancellation()
        guard b.count >= 6, b[0] == 0, b[1] == 0 else { return nil }
        if b[2] == 0x02 {
            try await transport.write(Spec.chNotify, [0, 0, 0x03, 0x00])
            return decrypt(Array(b.dropFirst(4)))
        }
        guard b[2] == 0x00 else { return nil }
        let fc = Bytes.readU16le(b, 4)
        guard (1...256).contains(fc) else { return nil }
        try await transport.write(Spec.chNotify, [0, 0, 0x01, 0x01]) // ready to receive
        var parts = [Int: [UInt8]]()
        var otherPackets: [(UInt16, [UInt8])] = []
        defer { pendingPackets.insert(contentsOf: otherPackets, at: 0) }
        let deadline = min(requestDeadline ?? .infinity, Self.now + 1.5)
        while parts.count < fc {
            guard let (s2, b2) = await nextPacket(until: deadline) else { break }
            if s2 == Spec.chNotify && b2.count >= 2 {
                let seq = Bytes.readU16le(b2, 0)
                if seq >= 1 && seq <= fc {
                    parts[seq] = Array(b2[2...])
                    continue
                }
            }
            // A report can arrive while the device is acknowledging our GET.
            otherPackets.append((s2, b2))
        }
        try Task.checkCancellation()
        try await transport.write(Spec.chNotify, [0, 0, 0x01, 0x00]) // received
        if parts.count != fc { return nil }
        var payload2 = [UInt8]()
        for index in 1...fc {
            guard let part = parts[index] else { return nil }
            payload2.append(contentsOf: part)
        }
        return decrypt(payload2)
    }

    private func decrypt(_ payload: [UInt8]) -> DeviceMessage? {
        guard payload.count >= 6 else { return nil }
        let wireCounter = UInt16(Bytes.readU16le(payload, 0))
        // Device replies can overtake reports that were encrypted and queued earlier.
        // Resolve the low 16 bits relative to the latest authenticated message.
        let counter: UInt32
        let nextWindow: UInt64
        if let highest = highestDeviceCounter {
            let offset = Int(Int16(bitPattern: wireCounter &- UInt16(truncatingIfNeeded: highest)))
            guard let candidate = UInt32(exactly: Int64(highest) + Int64(offset)) else { return nil }
            counter = candidate
            if offset <= 0 {
                let age = -offset
                guard age < UInt64.bitWidth else { return nil }
                let bit = UInt64(1) << age
                guard receivedDeviceCounters & bit == 0 else { return nil }
                nextWindow = receivedDeviceCounters | bit
            } else {
                nextWindow = (receivedDeviceCounters << offset) | 1
            }
        } else {
            counter = UInt32(wireCounter)
            nextWindow = 1
        }
        guard let message = Spec.decDev(sk: sk, counter: counter, ciphertext: Array(payload.dropFirst(2))) else { return nil }
        highestDeviceCounter = max(highestDeviceCounter ?? 0, counter)
        receivedDeviceCounters = nextWindow
        let windowSize = UInt32(UInt64.bitWidth)
        // Forget readings whose counters can no longer be accepted. Prune once per window.
        if counter >= lastPropertyPrune, counter - lastPropertyPrune >= windowSize {
            let oldestEligible = counter - windowSize + 1
            propertyReadings = propertyReadings.filter { $0.value.counter >= oldestEligible }
            lastPropertyPrune = counter
        }
        return DeviceMessage(bytes: message, counter: counter)
    }

    /// Records a reading and returns the newer reading when this one arrives late.
    private func record(_ property: Spec.ParsedObject, counter: UInt32) -> Spec.ParsedObject? {
        let key = (property.siid << 16) | property.piid
        if let latest = propertyReadings[key], latest.counter >= counter { return latest.property }
        if property.status == 0, let value = property.value, !value.isEmpty {
            propertyReadings[key] = PropertyReading(property: property, counter: counter)
        }
        return nil
    }

    private func reports(in message: DeviceMessage) -> [Spec.ParsedObject] {
        Spec.parsePush(message.bytes).filter { record($0, counter: message.counter) == nil }
    }

    private static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    private func nextPacket(until deadline: TimeInterval) async -> (UInt16, [UInt8])? {
        guard !Task.isCancelled else { return nil }
        let remaining = deadline - Self.now
        guard remaining > 0 else { return nil }
        if !pendingPackets.isEmpty { return pendingPackets.removeFirst() }
        return await transport.receive(timeoutMs: Int((remaining * 1000).rounded(.up)))
    }

    /// Wait for an unsolicited device push on the notify channel (no request sent) and
    /// return the properties it carries. Uses the device's counter, so it never touches
    /// `appCounter` — safe to call between GET/SET transactions.
    public func receivePush(timeoutMs: Int) async throws -> [Spec.ParsedObject] {
        let deadline = Self.now + Double(timeoutMs) / 1000
        while let (s, b) = await nextPacket(until: deadline) {
            if s == Spec.chNotify, let message = try await collectDeviceMessage(header: b) {
                let properties = reports(in: message)
                if !properties.isEmpty { return properties }
            }
        }
        return []
    }

    /// Read one property (the device serves only the first object in a request).
    public func get(siid: Int, piid: Int, typeCode: Int = 0, tid: Int? = nil, timeoutMs: Int = 8000) async throws -> Spec.ParsedObject? {
        let start = Self.now
        let deadline = start + Double(timeoutMs) / 1000
        let request = Spec.Request(siid: siid, piid: piid, typeCode: typeCode)
        func read(compact: Bool, until deadline: TimeInterval) async throws -> Spec.ParsedObject? {
            let identifier = tid ?? Int(appCounter % 65_535) + 1
            let frame = Spec.buildFrame([request], tid: identifier, op: 2)
            func property(in message: [UInt8]) -> Spec.ParsedObject? {
                let (objects, op) = Spec.parsePayload(message)
                guard op == 3, Bytes.readU16le(message, 2) == (identifier & 0xffff),
                      objects.count == 1, let property = objects.first,
                      property.siid == siid, property.piid == piid else { return nil }
                return property
            }
            let message = try await transaction(frame: frame, deadline: deadline, compact: compact) { property(in: $0) != nil }
            guard let message, let property = property(in: message.bytes) else { return nil }
            // A matching GET is a successful transaction even when a report contains a newer reading.
            return record(property, counter: message.counter) ?? property
        }
        // A GET has 11 plaintext bytes, 6 bytes of CCM overhead/counter and a 4-byte SINGLE header.
        if tid == nil, compactReadLimit >= 21 {
            let wasVerified = compactReadVerified
            let probeDeadline = min(deadline, start + min(0.32, Double(timeoutMs) / 2000))
            do {
                if let reply = try await read(compact: true, until: wasVerified ? deadline : probeDeadline) {
                    compactReadVerified = true
                    return reply
                }
            } catch {
                compactReadLimit = 0
                throw error
            }
            // This session proved unreliable in compact mode. A new request uses a new TID and nonce.
            compactReadLimit = 0
            if wasVerified { return nil }
        }
        return try await read(compact: false, until: deadline)
    }

    /// Write one property (op=0).
    public func set(siid: Int, piid: Int, typeCode: Int, value: [UInt8], tid: Int? = nil, timeoutMs: Int = 8000) async throws -> SetResult {
        let identifier = tid ?? Int(appCounter % 65_535) + 1
        let frame = Spec.buildFrame([Spec.Request(siid: siid, piid: piid, typeCode: typeCode, value: value)],
                                    tid: identifier, op: 0)
        func property(in message: [UInt8]) -> Spec.ParsedObject? {
            let (objects, op) = Spec.parseSetResponse(message)
            guard op == 1, Bytes.readU16le(message, 2) == (identifier & 0xffff) else { return nil }
            return objects.first { $0.siid == siid && $0.piid == piid }
        }
        let reply = try await transaction(frame: frame, deadline: Self.now + Double(timeoutMs) / 1000) { property(in: $0) != nil }
        guard let reply, let obj = property(in: reply.bytes) else {
            return SetResult(ok: false, status: nil)
        }
        return SetResult(ok: obj.status == 0, status: obj.status)
    }

    /// Invoke an action (op=5). The aiid rides in the piid field; `args` are optional
    /// in-params. No scooter actions are confirmed on this model — developer use only.
    public func action(siid: Int, aiid: Int, args: [UInt8] = [], tid: Int = 1, timeoutMs: Int = 8000) async throws -> SetResult {
        let req = Spec.Request(siid: siid, piid: aiid, typeCode: 0, value: args.isEmpty ? nil : args)
        let frame = Spec.buildFrame([req], tid: tid, op: 5)
        let pt = try await transaction(frame: frame, deadline: Self.now + Double(timeoutMs) / 1000) { message in
            Spec.parseSetResponse(message).objects.contains { $0.siid == siid && $0.piid == aiid }
        }
        guard let pt = pt else { return SetResult(ok: false, status: nil) }
        let (objects, _) = Spec.parseSetResponse(pt.bytes)
        guard let obj = objects.first else { return SetResult(ok: false, status: nil) }
        return SetResult(ok: obj.status == 0, status: obj.status)
    }
}
