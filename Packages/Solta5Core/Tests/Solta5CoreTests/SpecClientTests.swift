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

    private func singleReply(piid: Int, value: UInt8, tid: Int, counter: UInt32) -> (UInt16, [UInt8]) {
        let frame = Bytes.u16le(0x200e) + Bytes.u16le(tid) + [3, 1, 1] + Bytes.u16le(piid)
            + [0, 0, 1, 0x10, value]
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

        func write(sid: UInt16, data: [UInt8], withResponse: Bool) async throws {
            writes.append((sid, data))
        }

        func readValue(sid: UInt16) async throws -> [UInt8] { [] }

        func nextNotification(timeoutMs: Int) async -> (sid: UInt16, bytes: [UInt8])? {
            packets.isEmpty ? nil : packets.removeFirst()
        }

        func clearRx() { packets.removeAll() }
    }
}
