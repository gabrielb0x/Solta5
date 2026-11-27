import XCTest
@testable import Solta5Core

final class SpecRefreshTimingTests: XCTestCase {
    private let sessionKey = (0..<64).map(UInt8.init)

    func testMultipartWaitUsesTheRequestBudget() async throws {
        let link = ScriptedLink()
        let client = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        let timeoutMs = 750
        link.packets = [
            (Spec.chWrite, [0, 0, 1, 1]),
            (Spec.chNotify, [0, 0, 0, 0, 2, 0]),
            (Spec.chNotify, [1, 0, 1, 0]),
        ]

        let result = try await client.get(siid: 1, piid: 2, timeoutMs: timeoutMs)

        XCTAssertNil(result)
        let firstFragmentTimeout = try XCTUnwrap(link.receiveTimeouts.dropFirst(2).first)
        XCTAssertGreaterThan(firstFragmentTimeout, 0)
        XCTAssertLessThanOrEqual(firstFragmentTimeout, timeoutMs)
        XCTAssertTrue(link.receiveTimeouts.allSatisfy { $0 <= timeoutMs })
    }

    func testCompactReadUsesOneRequestWriteWhen21BytesFit() async throws {
        let link = ScriptedLink()
        let client = SpecClient(transport: Transport(link: link), sessionKey: sessionKey, compactReadLimit: 21)
        link.packets = [(Spec.chWrite, [0, 0, 3, 0])] + fragmented(batteryReply(percent: 88, tid: 1), counter: 1)

        let battery = try await client.get(siid: 1, piid: 2, timeoutMs: 800)

        XCTAssertEqual(battery?.value, [88])
        let writes = link.writes.filter { $0.sid == Spec.chWrite }
        XCTAssertEqual(writes.count, 1)
        XCTAssertEqual(writes.first?.bytes.count, 21)
        XCTAssertEqual(writes.first.map { Array($0.bytes.prefix(4)) }, [0, 0, 2, 0])
    }

    func testTwentyByteLinkKeepsFragmentedReads() async throws {
        let link = ScriptedLink()
        let client = SpecClient(transport: Transport(link: link), sessionKey: sessionKey, compactReadLimit: 20)
        link.packets = [(Spec.chWrite, [0, 0, 1, 1])] + fragmented(batteryReply(percent: 88, tid: 1), counter: 1)

        let battery = try await client.get(siid: 1, piid: 2, timeoutMs: 800)

        XCTAssertEqual(battery?.value, [88])
        let writes = link.writes.filter { $0.sid == Spec.chWrite }
        XCTAssertEqual(writes.map { Array($0.bytes.prefix(2)) }, [[0, 0], [1, 0]])
    }

    func testCompactProbeFallsBackWithFreshCounterAndIgnoresDelayedReply() async throws {
        let link = ScriptedLink()
        let client = SpecClient(transport: Transport(link: link), sessionKey: sessionKey, compactReadLimit: 244)
        link.packetsOnFragmentedStart = [(Spec.chWrite, [0, 0, 1, 1])]
            + fragmented(batteryReply(percent: 19, tid: 1), counter: 1)
            + fragmented(batteryReply(percent: 88, tid: 2), counter: 2)

        let battery = try await client.get(siid: 1, piid: 2, timeoutMs: 800)

        XCTAssertEqual(battery?.value, [88])
        XCTAssertEqual(client.appCounter, 2)
        let writes = link.writes.filter { $0.sid == Spec.chWrite }.map(\.bytes)
        XCTAssertEqual(writes.count, 3)
        XCTAssertEqual(writes.map { Array($0.prefix(4)) }, [[0, 0, 2, 0], [0, 0, 0, 0], [1, 0, 1, 0]])
    }

    func testTerminalLoginReplyLeavesFollowingPacketsForTelemetry() async {
        let link = ScriptedLink()
        let transport = Transport(link: link)
        let following = [UInt8](arrayLiteral: 0, 0, 0, 0, 1, 0)
        link.packets = [(Ch.control, [0x21, 0, 0, 0]), (Spec.chNotify, following)]

        let result = await transport.waitForControlResponse([0x21, 0x22], timeoutMs: 3000)

        XCTAssertEqual(result?.first, 0x21)
        XCTAssertEqual(link.receiveTimeouts.count, 1)
        let next = await transport.receive(timeoutMs: 100)
        XCTAssertEqual(next?.bytes, following)
    }

    @MainActor
    func testNextReadStillReceivesPushAndIgnoresLateReplyAfterTruncation() async throws {
        let link = ScriptedLink()
        let client = SpecClient(transport: Transport(link: link), sessionKey: sessionKey)
        var reports: [Spec.ParsedObject] = []
        client.onPush = { reports.append(contentsOf: $0) }

        let earlierBattery = batteryReply(percent: 17, tid: 21)
        let earlierFrames = fragmented(earlierBattery, counter: 1)
        link.packets = [(Spec.chWrite, [0, 0, 1, 1])] + Array(earlierFrames.prefix(2))
        let missed = try await client.get(siid: 1, piid: 2, tid: 21, timeoutMs: 750)
        XCTAssertNil(missed)

        let report = Spec.buildFrame([Spec.Request(siid: 2, piid: 7, typeCode: 1, value: [2])],
                                     tid: 0, op: 4)
        link.packets = [
            (Spec.chWrite, [0, 0, 1, 1]),
            (Spec.chNotify, [0, 0, 2, 0] + encrypted(earlierBattery, counter: 1)),
            (Spec.chNotify, [0, 0, 2, 0] + encrypted(report, counter: 2)),
        ] + fragmented(batteryReply(percent: 89, tid: 22), counter: 3)

        let battery = try await client.get(siid: 1, piid: 2, tid: 22, timeoutMs: 750)

        XCTAssertEqual(battery?.value, [89])
        XCTAssertEqual(reports.map(\.piid), [7])
        XCTAssertEqual(reports.first?.value, [2])
    }

    private func batteryReply(percent: UInt8, tid: Int) -> [UInt8] {
        Bytes.u16le(0x200e) + Bytes.u16le(tid) + [3, 1, 1, 2, 0, 0, 0, 1, 0x10, percent]
    }

    private func fragmented(_ frame: [UInt8], counter: UInt32) -> [(UInt16, [UInt8])] {
        let wire = encrypted(frame, counter: counter)
        let pieces = stride(from: 0, to: wire.count, by: 18).map { start in
            Array(wire[start..<min(start + 18, wire.count)])
        }
        return [(Spec.chNotify, [0, 0, 0, 0] + Bytes.u16le(pieces.count))]
            + pieces.enumerated().map { (Spec.chNotify, Bytes.u16le($0.offset + 1) + $0.element) }
    }

    private func encrypted(_ frame: [UInt8], counter: UInt32) -> [UInt8] {
        let nonce = Array(sessionKey[32..<36]) + [0, 0, 0, 0] + Bytes.u32le(counter)
        let ciphertext = CCM.encrypt(key: Array(sessionKey[0..<16]), nonce: nonce, plaintext: frame, tagLength: 4)
        return Bytes.u16le(Int(counter & 0xffff)) + ciphertext
    }

    private final class ScriptedLink: ChannelLink {
        var packets: [(UInt16, [UInt8])] = []
        var packetsOnFragmentedStart: [(UInt16, [UInt8])] = []
        private(set) var writes: [(sid: UInt16, bytes: [UInt8])] = []
        private(set) var receiveTimeouts: [Int] = []

        func write(sid: UInt16, data: [UInt8], withResponse: Bool) async throws {
            writes.append((sid, data))
            if sid == Spec.chWrite, data.starts(with: [0, 0, 0]) {
                packets.append(contentsOf: packetsOnFragmentedStart)
                packetsOnFragmentedStart.removeAll()
            }
        }

        func readValue(sid: UInt16) async throws -> [UInt8] { [] }

        func nextNotification(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
            receiveTimeouts.append(timeoutMs)
            return packets.isEmpty ? nil : packets.removeFirst()
        }

        func clearRx() { packets.removeAll() }
    }
}
