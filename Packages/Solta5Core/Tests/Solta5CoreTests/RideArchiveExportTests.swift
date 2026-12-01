import Foundation
import XCTest
@testable import Solta5Core

final class RideArchiveExportTests: XCTestCase {
    func testExportsTypedReadingsWithSafeCSVAndExactJSONText() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let destination = directory.appendingPathComponent("ride.zip")
        let start = Date(timeIntervalSince1970: 1_000)
        let formulaText = [" \t=HYPERLINK(\"file\",\"label\")\r\nLine", "+1", "-1", "@SUM(A1)"]
        let samples = try formulaText.map { value in
            try sample(4, 5, type: 10, bytes: Array(value.utf8), at: start)
        }
        let current = try sample(1, 5, type: 4, bytes: Bytes.u16le(Int(UInt16(bitPattern: -280))),
                                 at: start.addingTimeInterval(0.25),
                                 derived: RideTelemetryDerived(batteryWatts: -140, powerDirectionKnown: true,
                                                               estimatedHeatLossWatts: 9))
        let precision = try sample(2, 6, type: 7, bytes: Array(repeating: 255, count: 8), at: start)
        let diagnostic = try sample(6, 1, type: 10, bytes: Array("private-diagnostic".utf8), at: start)
        let summary = RideArchiveSummary(id: UUID(), startedAt: start, endedAt: start.addingTimeInterval(1),
                                         sampleCount: 7, isInterrupted: false)

        var readerCalls = 0
        try RideArchiveExport.write(summary: summary, to: destination) { visit in
            readerCalls += 1
            for reading in samples + [current, precision, diagnostic] {
                try visit(reading)
            }
        }
        XCTAssertEqual(readerCalls, 1)

        let entries = try readStoredEntries(destination)
        XCTAssertEqual(Set(entries.keys), ["manifest.json", "README.md", "telemetry.csv", "telemetry.jsonl"])
        let manifestData = try XCTUnwrap(entries["manifest.json"])
        let manifest = try XCTUnwrap(JSONSerialization.jsonObject(with: manifestData) as? [String: Any])
        XCTAssertEqual(manifest["row_count"] as? Int, 6)
        XCTAssertEqual(manifest["started_at_utc"] as? String, "1970-01-01T00:16:40.000Z")

        let csv = String(decoding: try XCTUnwrap(entries["telemetry.csv"]), as: UTF8.self)
        XCTAssertTrue(csv.contains("\"' \t=HYPERLINK(\"\"file\"\",\"\"label\"\")\r\nLine\""))
        for value in formulaText.dropFirst() {
            XCTAssertTrue(csv.contains(",'\(value),"))
        }
        XCTAssertFalse(csv.contains("private-diagnostic"))

        let json = String(decoding: try XCTUnwrap(entries["telemetry.jsonl"]), as: UTF8.self)
        let rows = try json.split(separator: "\n").map { line in
            try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
        }
        XCTAssertEqual(rows.compactMap { $0["raw_value"] as? String },
                       formulaText + ["-280", "18446744073709551615"])
        XCTAssertEqual(rows.count, 6)
        let reading = try XCTUnwrap(rows.dropFirst(formulaText.count).first)
        XCTAssertEqual(reading["timestamp_utc"] as? String, "1970-01-01T00:16:40.250Z")
        XCTAssertEqual(reading["elapsed_seconds"] as? Double, 0.25)
        XCTAssertEqual(reading["source"] as? String, "scooter_ble")
        XCTAssertEqual(reading["unit"] as? String, "A")
        XCTAssertEqual(try XCTUnwrap(reading["normalized_value"] as? Double), -2.8, accuracy: 0.0001)
        XCTAssertEqual(reading["derived_source"] as? String, "app_calculated")
        XCTAssertEqual((reading["derived"] as? [String: Any])?["battery_watts"] as? Double, -140)
    }

    func testReadFailureCleansScratchFilesAndExistingExportIsPreserved() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let destination = directory.appendingPathComponent("ride.zip")
        let start = Date(timeIntervalSince1970: 1_000)
        let summary = RideArchiveSummary(id: UUID(), startedAt: start, endedAt: nil,
                                         sampleCount: 1, isInterrupted: true)
        let battery = try sample(1, 2, type: 1, bytes: [80], at: start)

        XCTAssertThrowsError(try RideArchiveExport.write(summary: summary, to: destination) { visit in
            try visit(battery)
            throw CancellationError()
        }) { error in
            XCTAssertTrue(error is CancellationError)
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), [])

        try RideArchiveExport.write(summary: summary, samples: [battery], to: destination)
        let original = try Data(contentsOf: destination)
        XCTAssertThrowsError(try RideArchiveExport.write(summary: summary, samples: [], to: destination))
        XCTAssertEqual(try Data(contentsOf: destination), original)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), ["ride.zip"])
    }

    private func sample(
        _ siid: Int, _ piid: Int, type: Int, bytes: [UInt8], at date: Date, derived: RideTelemetryDerived? = nil
    ) throws -> RideTelemetrySample {
        let property = Spec.ParsedObject(siid: siid, piid: piid, status: 0, tcode: type, value: bytes)
        return try XCTUnwrap(RideTelemetrySample(property: property, at: date, derived: derived))
    }

    private func makeDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Solta5-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        return directory
    }

    private func readStoredEntries(_ url: URL) throws -> [String: Data] {
        let bytes = [UInt8](try Data(contentsOf: url))
        var entries: [String: Data] = [:]
        var offset = 0
        while bytes.count - offset >= 30, Bytes.readU32le(bytes, offset) == 0x04034B50 {
            XCTAssertEqual(Bytes.readU16le(bytes, offset + 8), 0)
            let checksum = Bytes.readU32le(bytes, offset + 14)
            let size = Int(Bytes.readU32le(bytes, offset + 18))
            XCTAssertEqual(size, Int(Bytes.readU32le(bytes, offset + 22)))
            let nameStart = offset + 30
            let nameEnd = nameStart + Bytes.readU16le(bytes, offset + 26)
            let bodyStart = nameEnd + Bytes.readU16le(bytes, offset + 28)
            let bodyEnd = bodyStart + size
            guard bodyEnd <= bytes.count else { throw CocoaError(.fileReadCorruptFile) }
            let name = String(decoding: bytes[nameStart..<nameEnd], as: UTF8.self)
            let body = Array(bytes[bodyStart..<bodyEnd])
            XCTAssertEqual(crc32(body), checksum)
            entries[name] = Data(body)
            offset = bodyEnd
        }
        return entries
    }
}
