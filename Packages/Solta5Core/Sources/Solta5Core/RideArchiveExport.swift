import Foundation

/// Exports one ride as a ZIP with UTF-8 CSV and JSON Lines views of the same readings.
public enum RideArchiveExport {
    public enum ExportError: LocalizedError {
        case invalidDate
        case archiveTooLarge
        case cannotCreateFile

        public var errorDescription: String? {
            switch self {
            case .invalidDate: return "A ride timestamp could not be exported."
            case .archiveTooLarge: return "This ride is too large for a ZIP export."
            case .cannotCreateFile: return "The ride export file could not be created."
            }
        }
    }

    public static func write(summary: RideArchiveSummary, samples: [RideTelemetrySample], to destination: URL) throws {
        try write(summary: summary, to: destination) { visit in
            for sample in samples {
                try visit(sample)
            }
        }
    }

    /// Reads each sample once, leaves an existing destination intact and publishes the ZIP only after success.
    public static func write(
        summary: RideArchiveSummary,
        to destination: URL,
        readSamples: (_ visit: (RideTelemetrySample) throws -> Void) throws -> Void
    ) throws {
        try Task.checkCancellation()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let startedAtUTC = try timestamp(summary.startedAt, formatter: formatter)
        let endedAtUTC = try summary.endedAt.map { try timestamp($0, formatter: formatter) }
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

        let fileManager = FileManager.default
        guard !fileManager.fileExists(atPath: destination.path) else {
            throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: destination.path])
        }
        let scratch = destination.deletingLastPathComponent()
            .appendingPathComponent(".solta5-export-\(UUID().uuidString)", isDirectory: true)
        #if os(iOS)
        let protection: [FileAttributeKey: Any]? = [.protectionKey: FileProtectionType.complete]
        #else
        let protection: [FileAttributeKey: Any]? = nil
        #endif
        try fileManager.createDirectory(at: scratch, withIntermediateDirectories: false, attributes: protection)
        defer { try? fileManager.removeItem(at: scratch) }
        let zipURL = scratch.appendingPathComponent("ride.zip")
        let jsonURL = scratch.appendingPathComponent("rows.jsonl")
        try withNewFile(zipURL, attributes: protection) { zipFile in
            var zip = StoredZIP(file: zipFile)
            var rowCount = 0
            try withNewFile(jsonURL, attributes: protection) { jsonFile in
                // Build both row formats in one pass. Only the JSONL entry needs a staging file.
                var json = BufferedOutput(file: jsonFile)
                var jsonSize: UInt64 = 0
                try zip.add("telemetry.csv") { csv in
                    try csv.write(Data((columns.joined(separator: ",") + "\r\n").utf8))
                    try readSamples { sample in
                        try Task.checkCancellation()
                        guard sample.canArchive, let name = sample.propertyName,
                              sample.siid != 6, sample.propertyKey != "3.9",
                              !Catalog.dangerousExcluded.contains(sample.propertyKey) else { return }
                        let row = Row(sample: sample, property: name,
                                      timestampUTC: try timestamp(sample.recordedAt, formatter: formatter),
                                      elapsedSeconds: sample.recordedAt.timeIntervalSince(summary.startedAt))
                        let csvRow = row.csv
                        let jsonRow = try encoder.encode(row)
                        jsonSize += UInt64(jsonRow.count) + 1
                        guard jsonSize + UInt64(csv.size) + UInt64(csvRow.count) <= UInt64(csv.maximumSize) else {
                            throw ExportError.archiveTooLarge
                        }
                        try csv.write(csvRow)
                        try json.write(jsonRow)
                        try json.write(newline)
                        rowCount += 1
                    }
                }
                try json.flush()
                try jsonFile.seek(toOffset: 0)
                try zip.add("telemetry.jsonl") { entry in
                    while let chunk = try jsonFile.read(upToCount: BufferedOutput.chunkSize), !chunk.isEmpty {
                        try Task.checkCancellation()
                        try entry.write(chunk)
                    }
                }
            }
            let manifest = Manifest(rideID: summary.id, startedAtUTC: startedAtUTC, endedAtUTC: endedAtUTC,
                                    isInterrupted: summary.isInterrupted, rowCount: rowCount)
            let manifestData = try encoder.encode(manifest)
            try zip.add("manifest.json") { try $0.write(manifestData) }
            try zip.add("README.md") { try $0.write(Data(readme.utf8)) }
            try zip.finish()
            try zipFile.synchronize()
        }
        try Task.checkCancellation()
        try fileManager.moveItem(at: zipURL, to: destination)
    }

    private static let newline = Data([0x0A])

    private static func withNewFile(
        _ url: URL, attributes: [FileAttributeKey: Any]?, _ use: (FileHandle) throws -> Void
    ) throws {
        guard FileManager.default.createFile(atPath: url.path, contents: nil, attributes: attributes) else {
            throw ExportError.cannotCreateFile
        }
        let file = try FileHandle(forUpdating: url)
        var closed = false
        defer { if !closed { try? file.close() } }
        try use(file)
        try file.close()
        closed = true
    }

    private static func timestamp(_ date: Date, formatter: ISO8601DateFormatter) throws -> String {
        guard (-62_135_596_800.0..<253_402_300_800.0).contains(date.timeIntervalSince1970) else {
            throw ExportError.invalidDate
        }
        return formatter.string(from: date)
    }

    private struct Manifest: Encodable {
        let format = "solta5_ride_export"
        let version = 1
        let rideID: UUID
        let startedAtUTC: String
        let endedAtUTC: String?
        let isInterrupted: Bool
        let rowCount: Int
        let csv = "telemetry.csv"
        let jsonl = "telemetry.jsonl"
        let readme = "README.md"
    }

    private static let columns = [
        "timestamp_utc", "elapsed_seconds", "source", "siid", "piid", "property", "type_code",
        "raw_type", "raw_value", "normalized_value", "unit", "derived_source", "battery_watts",
        "power_direction_known", "average_speed_kph", "estimated_heat_loss_watts",
        "estimated_temperature_rise_celsius",
    ]

    private struct Row: Encodable {
        let timestampUTC: String
        let elapsedSeconds: Double
        let source = "scooter_ble"
        let siid: Int
        let piid: Int
        let property: String
        let typeCode: Int
        let rawType: String
        let rawValue: String
        let normalizedValue: Double?
        let unit: String?
        let derivedSource: String?
        let derived: RideTelemetryDerived?

        init(sample: RideTelemetrySample, property: String, timestampUTC: String, elapsedSeconds: Double) {
            self.timestampUTC = timestampUTC
            self.elapsedSeconds = elapsedSeconds
            siid = sample.siid
            piid = sample.piid
            self.property = property
            typeCode = sample.typeCode
            switch sample.value {
            case .boolean(let value): (rawType, rawValue) = ("boolean", String(value))
            case .integer(let value): (rawType, rawValue) = ("integer", String(value))
            case .unsigned(let value): (rawType, rawValue) = ("unsigned", String(value))
            case .decimal(let value): (rawType, rawValue) = ("decimal", String(value))
            case .text(let value): (rawType, rawValue) = ("text", value)
            }
            normalizedValue = sample.normalizedNumber
            unit = sample.unit
            derivedSource = sample.derived == nil ? nil : "app_calculated"
            derived = sample.derived
        }

        var csv: Data {
            let fields: [String] = [
                timestampUTC, String(elapsedSeconds), source, String(siid), String(piid), property,
                String(typeCode), rawType, rawType == "text" ? Self.spreadsheetText(rawValue) : rawValue,
                Self.number(normalizedValue), Self.spreadsheetText(unit ?? ""), derivedSource ?? "",
                Self.number(derived?.batteryWatts), derived?.powerDirectionKnown.map { String($0) } ?? "",
                Self.number(derived?.averageSpeedKph), Self.number(derived?.estimatedHeatLossWatts),
                Self.number(derived?.estimatedTemperatureRiseCelsius),
            ]
            return Data((fields.map(Self.quoteCSV).joined(separator: ",") + "\r\n").utf8)
        }

        private static func number(_ number: Double?) -> String {
            number.map { String($0) } ?? ""
        }

        private static func spreadsheetText(_ text: String) -> String {
            let firstContent = text.drop(while: { $0.isWhitespace || $0 == "\u{FEFF}" }).first
            let startsWithControl = text.first?.unicodeScalars.first.map { $0.value < 0x20 } ?? false
            if startsWithControl || firstContent.map({ "=+-@＝＋－＠".contains($0) }) == true {
                return "'" + text
            }
            return text
        }

        private static func quoteCSV(_ field: String) -> String {
            guard field.utf8.contains(where: { $0 == 0x22 || $0 == 0x2C || $0 == 0x0D || $0 == 0x0A }) else {
                return field
            }
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
    }

    private static let readme = """
        # Solta5 ride export v1

        - `manifest.json` identifies the ride, its UTC start and end, whether it was interrupted,
          and the number of exported measurements. An absent end represents an unfinished recording.
        - `telemetry.jsonl` contains one UTF-8 JSON object per line, in recording order.
        - `telemetry.csv` contains the same measurements, with derived values in separate columns.

        `timestamp_utc` is the app's reception time in ISO 8601 UTC. `elapsed_seconds` is the offset
        from the ride start, based on the same clock, so a system clock adjustment can affect it.
        `source` is `scooter_ble`. The archive does not distinguish query replies from unsolicited reports.
        `siid` and `piid` identify the scooter property. `property` gives its catalog name.
        `type_code` is its wire type code. `raw_type` names the decoded type.

        `raw_value` is the original decoded value before scaling. JSON represents it as a string to
        preserve 64-bit integer precision. The CSV prefixes formula-like text with an apostrophe
        for spreadsheet import. Use JSONL for exact text. `normalized_value` is the scaled numeric
        value when available. `unit` gives its metric unit when known. Empty CSV fields and absent
        JSON keys indicate unavailable values.

        `derived_source` is `app_calculated` when the row includes derived values.
        `battery_watts` describes battery-side electrical power. If `power_direction_known` is true,
        positive means discharge and negative means energy entering the pack. If false, use the magnitude.
        `average_speed_kph` is average speed in km/h. `estimated_heat_loss_watts` is modeled motor heat
        loss. `estimated_temperature_rise_celsius` is the model's temperature rise above its baseline.
        Thermal fields are estimates from observed load with uncalibrated coefficients.

        The files contain ride measurements and derived values. Credentials, device serial numbers,
        transport frames, raw diagnostics and embedded historical ride records are excluded.
        """ + "\n"
}

private struct BufferedOutput {
    static let chunkSize = 64 * 1024
    let file: FileHandle
    private var pending = Data()

    init(file: FileHandle) {
        self.file = file
    }

    mutating func write(_ data: Data) throws {
        if pending.count + data.count >= Self.chunkSize {
            try flush()
        }
        if data.count >= Self.chunkSize {
            try file.write(contentsOf: data)
        } else {
            pending.append(data)
        }
    }

    mutating func flush() throws {
        guard !pending.isEmpty else { return }
        try file.write(contentsOf: pending)
        pending.removeAll(keepingCapacity: true)
    }
}

/// Small classic ZIP writer for stored entries. File lengths and offsets use 32-bit ZIP fields.
private struct StoredZIP {
    let file: FileHandle
    private var centralDirectory = Data()
    private var entryCount = 0

    private static let maxOffset = UInt64(UInt32.max - 1)

    init(file: FileHandle) {
        self.file = file
    }

    mutating func add(_ name: String, contents: (inout Entry) throws -> Void) throws {
        let nameData = Data(name.utf8)
        let start = try file.offset()
        let bodyStart = start + 30 + UInt64(nameData.count)
        guard nameData.count <= Int(UInt16.max), bodyStart <= Self.maxOffset else {
            throw RideArchiveExport.ExportError.archiveTooLarge
        }

        var header = Data()
        header.append(contentsOf: Bytes.u32le(0x04034B50))
        header.append(Self.entryFields)
        header.append(Data(count: 12)) // CRC and lengths, patched after writing the entry.
        header.append(contentsOf: Bytes.u16le(nameData.count))
        header.append(contentsOf: Bytes.u16le(0))
        header.append(nameData)
        try file.write(contentsOf: header)

        var entry = Entry(output: BufferedOutput(file: file), maximumSize: UInt32(Self.maxOffset - bodyStart))
        try contents(&entry)
        try entry.output.flush()
        var crcAndSizes = Data(Bytes.u32le(entry.checksum ^ 0xFFFFFFFF))
        crcAndSizes.append(contentsOf: Bytes.u32le(entry.size))
        crcAndSizes.append(contentsOf: Bytes.u32le(entry.size))
        try file.seek(toOffset: start + 14)
        try file.write(contentsOf: crcAndSizes)
        try file.seek(toOffset: bodyStart + UInt64(entry.size))

        centralDirectory.append(contentsOf: Bytes.u32le(0x02014B50))
        centralDirectory.append(contentsOf: Bytes.u16le(20)) // Creator version.
        centralDirectory.append(Self.entryFields)
        centralDirectory.append(crcAndSizes)
        centralDirectory.append(contentsOf: Bytes.u16le(nameData.count))
        centralDirectory.append(Data(count: 12)) // Extra/comment lengths, disk and file attributes.
        centralDirectory.append(contentsOf: Bytes.u32le(UInt32(start)))
        centralDirectory.append(nameData)
        entryCount += 1
    }

    func finish() throws {
        let directoryOffset = try file.offset()
        guard entryCount < Int(UInt16.max),
              UInt64(centralDirectory.count) + directoryOffset + 22 <= Self.maxOffset else {
            throw RideArchiveExport.ExportError.archiveTooLarge
        }
        try file.write(contentsOf: centralDirectory)
        var end = Data(Bytes.u32le(0x06054B50))
        end.append(Data(count: 4)) // Disk numbers.
        end.append(contentsOf: Bytes.u16le(entryCount))
        end.append(contentsOf: Bytes.u16le(entryCount))
        end.append(contentsOf: Bytes.u32le(UInt32(centralDirectory.count)))
        end.append(contentsOf: Bytes.u32le(UInt32(directoryOffset)))
        end.append(contentsOf: Bytes.u16le(0))
        try file.write(contentsOf: end)
    }

    private static let entryFields = Data(
        Bytes.u16le(20) + Bytes.u16le(0x0800) + Bytes.u16le(0) + Bytes.u16le(0) + Bytes.u16le(0x0021)
    ) // ZIP 2.0, UTF-8 names, stored, 00:00 on 1980-01-01.

    struct Entry {
        var output: BufferedOutput
        let maximumSize: UInt32
        private(set) var size: UInt32 = 0
        private(set) var checksum: UInt32 = 0xFFFFFFFF

        init(output: BufferedOutput, maximumSize: UInt32) {
            self.output = output
            self.maximumSize = maximumSize
        }

        mutating func write(_ data: Data) throws {
            guard let count = UInt32(exactly: data.count), count <= maximumSize - size else {
                throw RideArchiveExport.ExportError.archiveTooLarge
            }
            checksum = updateCRC32(checksum, with: data)
            try output.write(data)
            size += count
        }
    }
}
