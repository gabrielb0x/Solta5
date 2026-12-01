import Foundation
import XCTest
@testable import Solta5Core

final class RideArchiveStoreTests: XCTestCase {
    func testFinishesAndOpensATypedRide() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let startedAt = Date(timeIntervalSince1970: 1_000)
        let store = RideArchiveStore(directory: directory)
        let ride = try store.begin(at: startedAt)
        XCTAssertThrowsError(try store.begin(at: startedAt))
        XCTAssertEqual(try store.summaries(), [])

        let speed = try XCTUnwrap(RideTelemetrySample(
            property: property(2, 1, code: 3, bytes: Bytes.u16le(2_450)), at: startedAt
        ))
        let derived = RideTelemetryDerived(batteryWatts: -140, powerDirectionKnown: true,
                                           estimatedHeatLossWatts: 9, estimatedTemperatureRiseCelsius: 1.5)
        let current = try XCTUnwrap(RideTelemetrySample(
            property: property(1, 5, code: 4, bytes: Bytes.u16le(Int(UInt16(bitPattern: -280)))),
            at: startedAt.addingTimeInterval(1), derived: derived
        ))
        try store.append(speed)
        try store.append(current)
        try store.checkpoint()
        XCTAssertEqual(store.activeSummary?.sampleCount, 2)

        let completed = try XCTUnwrap(store.finish(at: startedAt.addingTimeInterval(2)))
        XCTAssertNil(store.activeSummary)
        XCTAssertEqual(completed.id, ride.id)
        XCTAssertEqual(completed.sampleCount, 2)
        XCTAssertFalse(completed.isInterrupted)

        var saved: [RideTelemetrySample] = []
        let reopened = RideArchiveStore(directory: directory)
        XCTAssertEqual(try reopened.summaries(), [completed])
        try reopened.readSamples(in: ride.id) { saved.append($0) }
        XCTAssertEqual(saved, [speed, current])
        XCTAssertEqual(saved.first?.value, .unsigned(2_450))
        XCTAssertEqual(saved.first?.normalizedNumber, 24.5)
        XCTAssertEqual(saved.first?.unit, "km/h")
        XCTAssertEqual(saved.last?.value, .integer(-280))
        XCTAssertEqual(try XCTUnwrap(saved.last?.normalizedNumber), -2.8, accuracy: 0.0001)
        XCTAssertEqual(saved.last?.derived, derived)
    }

    func testRelaunchRecoversCompleteRowsBeforeAPartialWrite() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let startedAt = Date(timeIntervalSince1970: 2_000)
        var original: RideArchiveStore? = RideArchiveStore(directory: directory)
        let interrupted = try XCTUnwrap(original?.begin(at: startedAt))
        let sample = try batterySample(at: startedAt.addingTimeInterval(10))
        try original?.append(sample)
        let url = try XCTUnwrap(original?.archiveURL(for: interrupted.id))
        original = nil

        let handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("{\"reading\":{\"partial".utf8))
        try handle.close()

        let relaunched = RideArchiveStore(directory: directory)
        let recovered = try XCTUnwrap(relaunched.summaries().first)
        XCTAssertEqual(recovered.id, interrupted.id)
        XCTAssertEqual(recovered.sampleCount, 1)
        XCTAssertEqual(recovered.endedAt, sample.recordedAt)
        XCTAssertTrue(recovered.isInterrupted)
        var saved: [RideTelemetrySample] = []
        try relaunched.readSamples(in: recovered.id) { saved.append($0) }
        XCTAssertEqual(saved, [sample])

        let newRide = try relaunched.begin(at: startedAt.addingTimeInterval(30))
        try relaunched.finish(at: startedAt.addingTimeInterval(33))
        XCTAssertEqual(try relaunched.summaries().map(\.id), [newRide.id, recovered.id])
    }

    func testChangedArchiveInvalidatesIndex() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let date = Date(timeIntervalSince1970: 3_000)
        let store = RideArchiveStore(directory: directory)
        let ride = try store.begin(at: date)
        try store.append(batterySample(at: date))
        try store.finish(at: date.addingTimeInterval(20))
        XCTAssertEqual(try store.summaries().first?.isInterrupted, false)

        let url = store.archiveURL(for: ride.id)
        let bytes = try Data(contentsOf: url)
        let lastReadingBoundary = try XCTUnwrap(bytes.dropLast().lastIndex(of: 10))
        try Data(bytes[...lastReadingBoundary]).write(to: url)

        let recovered = try XCTUnwrap(store.summaries().first)
        XCTAssertTrue(recovered.isInterrupted)
        XCTAssertEqual(recovered.endedAt, date)
        XCTAssertEqual(recovered.sampleCount, 1)
    }

    func testSensitiveUnknownMalformedAndFailedPropertiesAreExcluded() throws {
        let secret = property(4, 4, code: 10, bytes: Array("private-fixture".utf8))
        XCTAssertNil(RideTelemetrySample(property: secret))
        XCTAssertNil(RideTelemetrySample(property: property(9, 100, code: 1, bytes: [1])))
        XCTAssertNil(RideTelemetrySample(property: property(1, 2, code: 1, bytes: [101])))
        XCTAssertNil(RideTelemetrySample(property: property(1, 5, code: 4, bytes: [1])))
        XCTAssertNil(RideTelemetrySample(property: property(1, 2, code: 1, bytes: [67], status: 1)))

        let value = try XCTUnwrap(RideTelemetrySample(
            property: property(2, 6, code: 7, bytes: Array(repeating: 255, count: 8))
        ))
        XCTAssertEqual(value.value, .unsigned(.max))
        let encoded = try JSONEncoder().encode(value)
        XCTAssertEqual(try JSONDecoder().decode(RideTelemetrySample.self, from: encoded).value, .unsigned(.max))
    }

    func testStreamingReadsPreserveRowsAcrossChunkBoundaries() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let date = Date(timeIntervalSince1970: 4_000)
        let store = RideArchiveStore(directory: directory)
        let ride = try store.begin(at: date)
        for index in 0..<900 {
            try store.append(batterySample(at: date.addingTimeInterval(Double(index))))
        }
        try store.finish(at: date.addingTimeInterval(900))
        let bytes = try XCTUnwrap(store.archiveURL(for: ride.id).resourceValues(forKeys: [.fileSizeKey]).fileSize)
        XCTAssertGreaterThan(bytes, 65_536)
        var observed = 0
        try store.readSamples(in: ride.id) { sample in
            XCTAssertEqual(sample.recordedAt, date.addingTimeInterval(Double(observed)))
            observed += 1
        }
        XCTAssertEqual(observed, 900)
    }

    func testDeletesOnlyTheRequestedClosedRideAndItsIndex() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let date = Date(timeIntervalSince1970: 5_000)
        let store = RideArchiveStore(directory: directory)
        let saved = try store.begin(at: date)
        try store.append(batterySample(at: date))
        try store.finish(at: date)
        let current = try store.begin(at: date)
        let indexURL = directory.appendingPathComponent(saved.id.uuidString + ".index.json")
        XCTAssertTrue(FileManager.default.fileExists(atPath: indexURL.path))

        XCTAssertThrowsError(try store.deleteRide(id: current.id)) { error in
            XCTAssertEqual(error as? RideArchiveStore.ArchiveError, .cannotDeleteActiveRide)
        }
        try store.deleteRide(id: saved.id)
        try store.deleteRide(id: saved.id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: indexURL.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.archiveURL(for: saved.id).path))
        XCTAssertEqual(store.activeSummary?.id, current.id)
        try store.append(batterySample(at: date))
        try store.finish(at: date)
        XCTAssertEqual(try RideArchiveStore(directory: directory).summaries().map(\.id), [current.id])
    }

    private func property(_ siid: Int, _ piid: Int, code: Int, bytes: [UInt8], status: Int = 0) -> Spec.ParsedObject {
        Spec.ParsedObject(siid: siid, piid: piid, status: status, tcode: code, value: bytes)
    }

    private func batterySample(at date: Date) throws -> RideTelemetrySample {
        try XCTUnwrap(RideTelemetrySample(property: property(1, 2, code: 1, bytes: [67]), at: date))
    }

    private func makeDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Solta5-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        return directory
    }
}
