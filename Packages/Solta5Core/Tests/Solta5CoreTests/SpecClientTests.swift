import XCTest
@testable import Solta5Core

final class SpecClientTests: XCTestCase {
    private let sessionKey = (0..<64).map(UInt8.init)

    @MainActor
    func testGetKeepsAReportAndRejectsMismatchedReplies() async throws {
        let link = ScriptedLink()
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        var changes: [Spec.ParsedObject] = []
        spec.onPush = { changes += $0 }

        let report = Spec.buildFrame([Spec.Request(siid: 2, piid: 7, typeCode: 1, value: [2])], tid: 10, op: 4)
        link.packets = [
            (Spec.chNotify, [0, 0, 0, 0, 1, 0]),
            (Spec.chWrite, [0, 0, 1, 1]), // request ACK interleaved inside the incoming report
            (Spec.chNotify, [1, 0] + encrypted(report, counter: 1)),
            singleReply(piid: 2, value: 17, tid: 3, counter: 2),
            singleReply(piid: 3, value: 26, tid: 4, counter: 3),
            singleReply(piid: 2, value: 90, tid: 4, counter: 4),
        ]

        let battery = try await spec.get(siid: 1, piid: 2, tid: 4, timeoutMs: 800)
        XCTAssertEqual(battery?.value, [90])
        XCTAssertEqual(changes.map(\.piid), [7])
        XCTAssertEqual(changes.first?.value, [2])
        XCTAssertTrue(link.writes.contains { $0.sid == Spec.chWrite && $0.bytes.first == 1 })
        XCTAssertTrue(link.writes.contains { $0.sid == Spec.chNotify && $0.bytes == [0, 0, 3, 0] })
    }

    func testGetReturnsNilWhenOnlyAnotherPropertyAnswers() async throws {
        let link = ScriptedLink()
        link.packets = [(Spec.chWrite, [0, 0, 1, 1]), singleReply(piid: 3, value: 50, tid: 1, counter: 1)]
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)

        let battery = try await spec.get(siid: 1, piid: 2, timeoutMs: 500)
        XCTAssertNil(battery)
    }

    @MainActor
    func testOlderReportCanFollowAReplyWithoutReplacingNewerProperty() async throws {
        let link = ScriptedLink()
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        var changes: [Spec.ParsedObject] = []
        spec.onPush = { changes += $0 }
        link.packets = [
            (Spec.chWrite, [0, 0, 1, 1]),
            singleReply(piid: 2, value: 90, tid: 1, counter: 20),
            (Spec.chWrite, [0, 0, 1, 1]),
            singleReport(piid: 2, value: 80, counter: 19), // older battery reading
            singleReport(piid: 7, value: 24, counter: 18), // unseen report for another property
            singleReport(piid: 7, value: 24, counter: 18), // duplicate
            singleReport(piid: 2, value: 91, counter: 21),
            singleReply(piid: 3, value: 50, tid: 2, counter: 22),
        ]

        let battery = try await spec.get(siid: 1, piid: 2, tid: 1)
        let remaining = try await spec.get(siid: 1, piid: 3, tid: 2)
        XCTAssertEqual(battery?.value, [90])
        XCTAssertEqual(remaining?.value, [50])
        XCTAssertEqual(changes.map(\.piid), [7, 2])
        XCTAssertEqual(changes.compactMap(\.value), [[24], [91]])
    }

    func testReorderingAndDuplicateDetectionAcrossTheCounterWrap() async throws {
        let link = ScriptedLink()
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        link.packets = [
            singleReport(piid: 2, value: 90, counter: 0xfffe),
            singleReport(piid: 7, value: 24, counter: 0x10000),
            singleReport(piid: 3, value: 50, counter: 0xffff),
            singleReport(piid: 3, value: 50, counter: 0xffff),
            singleReport(piid: 2, value: 91, counter: 0x10001),
        ]

        var changes: [Spec.ParsedObject] = []
        for _ in 0..<4 { changes += try await spec.receivePush(timeoutMs: 100) }
        let exhausted = try await spec.receivePush(timeoutMs: 100)
        XCTAssertEqual(changes.map(\.piid), [2, 7, 3, 2])
        XCTAssertEqual(changes.compactMap(\.value), [[90], [24], [50], [91]])
        XCTAssertTrue(exhausted.isEmpty)
    }

    func testReplayWindowExpiresAndUnauthenticatedPacketCannotAdvanceIt() async throws {
        let link = ScriptedLink()
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        var corruptFuture = singleReport(piid: 6, value: 36, counter: 300)
        corruptFuture.1[corruptFuture.1.count - 1] ^= 1
        link.packets = [
            singleReport(piid: 2, value: 90, counter: 200),
            corruptFuture,
            singleReport(piid: 3, value: 50, counter: 136), // outside the window
            singleReport(piid: 7, value: 24, counter: 137), // oldest counter still in the window
            singleReport(piid: 8, value: 25, counter: 201),
        ]

        var changes: [Spec.ParsedObject] = []
        for _ in 0..<3 { changes += try await spec.receivePush(timeoutMs: 100) }
        let exhausted = try await spec.receivePush(timeoutMs: 100)
        XCTAssertEqual(changes.map(\.piid), [2, 7, 8])
        XCTAssertTrue(exhausted.isEmpty)
    }

    func testSupersededGetStillVerifiesCompactReads() async throws {
        let link = ScriptedLink()
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey, compactReadLimit: 21)
        link.packets = [
            singleReport(piid: 2, value: 91, counter: 11),
            singleReply(piid: 2, value: 90, tid: 1, counter: 10),
            singleReply(piid: 2, value: 92, tid: 2, counter: 12),
        ]

        let first = try await spec.get(siid: 1, piid: 2, timeoutMs: 800)
        XCTAssertEqual(first?.value, [91])
        link.receiveTimeouts.removeAll()
        let second = try await spec.get(siid: 1, piid: 2, timeoutMs: 800)
        XCTAssertEqual(second?.value, [92])
        XCTAssertGreaterThan(link.receiveTimeouts.first ?? 0, 320, "The matching first reply verified SINGLE")
        XCTAssertEqual(link.writes.filter { $0.sid == Spec.chWrite }.map { $0.bytes.count }, [21, 21])
    }

    func testSetIgnoresDelayedAcknowledgementAndWrongProperty() async throws {
        let link = ScriptedLink()
        let spec = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        link.packets = [
            (Spec.chWrite, [0, 0, 1, 1]),
            singleSetReply(piid: 4, status: 0, tid: 1, counter: 1),
            (Spec.chWrite, [0, 0, 1, 1]),
            singleSetReply(piid: 4, status: 0, tid: 1, counter: 2),
            singleSetReply(piid: 5, status: 0, tid: 2, counter: 3),
            singleSetReply(piid: 4, status: 0xf05f, tid: 2, counter: 4),
        ]

        let first = try await spec.set(siid: 2, piid: 4, typeCode: 0, value: [1])
        let second = try await spec.set(siid: 2, piid: 4, typeCode: 0, value: [0])
        XCTAssertTrue(first.ok)
        XCTAssertFalse(second.ok)
        XCTAssertEqual(second.status, 0xf05f)
    }

    private func singleReply(piid: Int, value: UInt8, tid: Int, counter: UInt32) -> (UInt16, [UInt8]) {
        let frame = Bytes.u16le(0x200e) + Bytes.u16le(tid) + [3, 1, 1] + Bytes.u16le(piid)
            + [0, 0, 1, 0x10, value]
        return (Spec.chNotify, [0, 0, 2, 0] + encrypted(frame, counter: counter))
    }

    private func singleReport(piid: Int, value: UInt8, counter: UInt32) -> (UInt16, [UInt8]) {
        let frame = Spec.buildFrame([Spec.Request(siid: 1, piid: piid, typeCode: 1, value: [value])],
                                    tid: 1, op: 4)
        return (Spec.chNotify, [0, 0, 2, 0] + encrypted(frame, counter: counter))
    }

    private func singleSetReply(piid: Int, status: Int, tid: Int, counter: UInt32) -> (UInt16, [UInt8]) {
        let frame = Bytes.u16le(0x200b) + Bytes.u16le(tid) + [1, 1, 2] + Bytes.u16le(piid) + Bytes.u16le(status)
        return (Spec.chNotify, [0, 0, 2, 0] + encrypted(frame, counter: counter))
    }

    private func encrypted(_ frame: [UInt8], counter: UInt32) -> [UInt8] {
        let nonce = Array(sessionKey[32..<36]) + [0, 0, 0, 0] + Bytes.u32le(counter)
        let ciphertext = CCM.encrypt(key: Array(sessionKey[0..<16]), nonce: nonce, plaintext: frame, tagLength: 4)
        return Bytes.u16le(Int(counter & 0xffff)) + ciphertext
    }

    private final class ScriptedLink: ChannelLink {
        var packets: [(UInt16, [UInt8])] = []
        var writes: [(sid: UInt16, bytes: [UInt8])] = []
        var receiveTimeouts: [Int] = []

        func write(sid: UInt16, data: [UInt8], withResponse: Bool) async throws {
            writes.append((sid, data))
        }

        func readValue(sid: UInt16) async throws -> [UInt8] { [] }

        func nextNotification(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
            receiveTimeouts.append(timeoutMs)
            return packets.isEmpty ? nil : packets.removeFirst()
        }

        func clearRx() { packets.removeAll() }
    }
}
