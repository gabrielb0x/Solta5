import Foundation

/// Local, append-only ride storage. Confine an instance to one actor or serial queue.
public final class RideArchiveStore {
    public enum ArchiveError: LocalizedError {
        case alreadyRecording
        case notRecording
        case cannotDeleteActiveRide
        case cannotSaveActiveRide
        case invalidDate
        case invalidSample
        case invalidArchive

        public var errorDescription: String? {
            switch self {
            case .alreadyRecording: return "A ride is already being recorded."
            case .notRecording: return "There is no active recording."
            case .cannotDeleteActiveRide: return "Stop recording before deleting this ride."
            case .cannotSaveActiveRide: return "Finish recording before saving this ride."
            case .invalidDate: return "The recording timestamp is invalid."
            case .invalidSample: return "The reading could not be saved."
            case .invalidArchive: return "This ride archive could not be opened."
            }
        }
    }

    private struct Header: Codable {
        let version: Int
        let id: UUID
        let startedAt: Date
    }

    private enum Row: Codable {
        case start(Header)
        case reading(RideTelemetrySample)
        case stop(Date)
    }

    private struct Index: Codable {
        let fileSize: Int
        let summary: RideArchiveSummary
    }

    private final class Recording {
        let header: Header
        let handle: FileHandle
        let isDraft: Bool
        var sampleCount = 0
        var lastSampleAt: Date?
        var lastCheckpoint = ProcessInfo.processInfo.systemUptime

        init(header: Header, handle: FileHandle, isDraft: Bool) {
            self.header = header
            self.handle = handle
            self.isDraft = isDraft
        }
    }

    private static let version = 1
    private static let maxRowSize = 1_048_576
    private let directory: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private var active: Recording?

    public init(directory: URL) {
        self.directory = directory
        encoder.dateEncodingStrategy = .millisecondsSince1970
        decoder.dateDecodingStrategy = .millisecondsSince1970
    }

    deinit {
        if let active {
            try? active.handle.synchronize()
            try? active.handle.close()
        }
    }

    public var activeSummary: RideArchiveSummary? {
        active.map { summary($0.header, endedAt: nil, sampleCount: $0.sampleCount, interrupted: false) }
    }

    public func archiveURL(for id: UUID, isDraft: Bool = false) -> URL {
        storageDirectory(isDraft: isDraft).appendingPathComponent(id.uuidString).appendingPathExtension("jsonl")
    }

    @discardableResult
    public func begin(at date: Date = Date(), asDraft: Bool = false) throws -> RideArchiveSummary {
        guard active == nil else { throw ArchiveError.alreadyRecording }
        guard date.timeIntervalSinceReferenceDate.isFinite else { throw ArchiveError.invalidDate }
        let storage = storageDirectory(isDraft: asDraft)
        try FileManager.default.createDirectory(at: storage, withIntermediateDirectories: true)
        #if os(iOS)
        if asDraft {
            var draftDirectory = storage
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? draftDirectory.setResourceValues(values)
        }
        #endif
        let header = Header(version: Self.version, id: UUID(), startedAt: date)
        let url = archiveURL(for: header.id, isDraft: asDraft)
        try encoded(.start(header)).write(to: url, options: Self.protected([.withoutOverwriting]))
        let handle = try FileHandle(forWritingTo: url)
        do {
            try handle.seekToEnd()
            try handle.synchronize()
        } catch {
            try? handle.close()
            throw error
        }
        active = Recording(header: header, handle: handle, isDraft: asDraft)
        return summary(header, endedAt: nil, sampleCount: 0, interrupted: false)
    }

    public func append(_ sample: RideTelemetrySample) throws {
        guard let active else { throw ArchiveError.notRecording }
        guard sample.canArchive else { throw ArchiveError.invalidSample }
        let bytes = try encoded(.reading(sample))
        do {
            // Write each row directly. Only the OS buffers the stream between checkpoints.
            try active.handle.write(contentsOf: bytes)
            active.sampleCount += 1
            active.lastSampleAt = max(active.lastSampleAt ?? sample.recordedAt, sample.recordedAt)
            if ProcessInfo.processInfo.systemUptime - active.lastCheckpoint >= 1 { try checkpoint() }
        } catch {
            // A failed write can leave a partial row. Never append more rows to that file.
            try? active.handle.close()
            self.active = nil
            throw error
        }
    }

    /// Synchronize already-written rows without ending the active ride.
    public func checkpoint() throws {
        guard let active else { return }
        try active.handle.synchronize()
        active.lastCheckpoint = ProcessInfo.processInfo.systemUptime
    }

    @discardableResult
    public func finish(at date: Date = Date()) throws -> RideArchiveSummary? {
        guard let active else { return nil }
        guard date.timeIntervalSinceReferenceDate.isFinite else { throw ArchiveError.invalidDate }
        defer {
            try? active.handle.close()
            self.active = nil
        }
        let end = max(date, active.header.startedAt, active.lastSampleAt ?? active.header.startedAt)
        try active.handle.write(contentsOf: encoded(.stop(end)))
        try active.handle.synchronize()
        let result = summary(active.header, endedAt: end, sampleCount: active.sampleCount, interrupted: false)
        cache(result, size: try? fileSize(archiveURL(for: result.id, isDraft: active.isDraft)), isDraft: active.isDraft)
        return result
    }

    /// Reads the saved rides, newest end first. A ride with no footer is recovered as interrupted.
    public func summaries() throws -> [RideArchiveSummary] {
        try summaries(isDraft: false)
    }

    /// Reads the finished and interrupted automatic captures available for review.
    public func draftSummaries() throws -> [RideArchiveSummary] {
        try summaries(isDraft: true).filter { $0.sampleCount > 0 }
    }

    /// Promotes the archive using one move between directories on the same volume.
    /// The JSONL stream is authoritative, so the index can be recreated after an interruption.
    @discardableResult
    public func saveDraft(id: UUID) throws -> RideArchiveSummary {
        guard active?.header.id != id else { throw ArchiveError.cannotSaveActiveRide }
        let source = archiveURL(for: id, isDraft: true)
        let destination = archiveURL(for: id)
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: source.path), fileManager.fileExists(atPath: destination.path) {
            return try indexedSummary(destination, id: id, isDraft: false)
        }
        let result = try indexedSummary(source, id: id, isDraft: true)
        guard result.sampleCount > 0 else { throw ArchiveError.invalidArchive }
        try fileManager.moveItem(at: source, to: destination)
        cache(result, size: try? fileSize(destination), isDraft: false)
        try? Self.removeIfPresent(indexURL(for: id, isDraft: true))
        return result
    }

    /// Removes expired or excess drafts. Saved rides and the current capture are exempt.
    @discardableResult
    public func pruneDrafts(olderThan cutoff: Date, keepingAtMost maximumCount: Int) throws -> [RideArchiveSummary] {
        var remaining: [RideArchiveSummary] = []
        for draft in try summaries(isDraft: true) {
            if draft.sampleCount > 0, (draft.endedAt ?? draft.startedAt) >= cutoff, remaining.count < maximumCount {
                remaining.append(draft)
            } else {
                try deleteRide(id: draft.id, isDraft: true)
            }
        }
        return remaining
    }

    /// Visit each usable reading in wire order without retaining the archive in memory.
    public func readSamples(in id: UUID, isDraft: Bool = false, _ visit: (RideTelemetrySample) throws -> Void) throws {
        _ = try scan(archiveURL(for: id, isDraft: isDraft), id: id, visit)
    }

    /// Delete a finished or recovered ride. A retry is safe if a file is already gone.
    public func deleteRide(id: UUID, isDraft: Bool = false) throws {
        guard active?.header.id != id else { throw ArchiveError.cannotDeleteActiveRide }
        try Self.removeIfPresent(indexURL(for: id, isDraft: isDraft))
        try Self.removeIfPresent(archiveURL(for: id, isDraft: isDraft))
    }

    private func summaries(isDraft: Bool) throws -> [RideArchiveSummary] {
        let storage = storageDirectory(isDraft: isDraft)
        guard FileManager.default.fileExists(atPath: storage.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(
            at: storage, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey], options: .skipsHiddenFiles
        )
        var archives: [RideArchiveSummary] = []
        for url in files where url.pathExtension == "jsonl" {
            guard let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent), id != active?.header.id,
                  (try url.resourceValues(forKeys: [.isRegularFileKey])).isRegularFile == true else { continue }
            do {
                let result = try indexedSummary(url, id: id, isDraft: isDraft)
                archives.append(result)
            } catch ArchiveError.invalidArchive {
                continue
            }
        }
        return archives.sorted {
            let lhs = $0.endedAt ?? $0.startedAt
            let rhs = $1.endedAt ?? $1.startedAt
            if lhs != rhs { return lhs > rhs }
            if $0.startedAt != $1.startedAt { return $0.startedAt > $1.startedAt }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    private func indexedSummary(_ url: URL, id: UUID, isDraft: Bool) throws -> RideArchiveSummary {
        let size = try fileSize(url)
        if let index = try? decoder.decode(Index.self, from: Data(contentsOf: indexURL(for: id, isDraft: isDraft))),
           index.summary.id == id, index.fileSize == size {
            return index.summary
        }
        let result = try scan(url, id: id)
        cache(result, size: size, isDraft: isDraft)
        return result
    }

    private static func removeIfPresent(_ url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return
        }
    }

    private func scan(
        _ url: URL, id: UUID, _ visit: (RideTelemetrySample) throws -> Void = { _ in }
    ) throws -> RideArchiveSummary {
        var header: Header?
        var count = 0
        var lastSampleAt: Date?
        var end: Date?
        try Self.readRows(url) { bytes in
            guard end == nil, let row = try? decoder.decode(Row.self, from: bytes) else { return }
            switch row {
            case .start(let value):
                guard header == nil, value.id == id, value.version == Self.version,
                      value.startedAt.timeIntervalSinceReferenceDate.isFinite else { throw ArchiveError.invalidArchive }
                header = value
            case .reading(let sample):
                guard header != nil, sample.canArchive else { return }
                count += 1
                lastSampleAt = max(lastSampleAt ?? sample.recordedAt, sample.recordedAt)
                try visit(sample)
            case .stop(let date):
                guard header != nil, date.timeIntervalSinceReferenceDate.isFinite else { return }
                end = date
            }
        }
        guard let header else { throw ArchiveError.invalidArchive }
        return summary(header, endedAt: max(end ?? header.startedAt, lastSampleAt ?? header.startedAt, header.startedAt),
                       sampleCount: count, interrupted: end == nil)
    }

    private static func readRows(_ url: URL, _ visit: (Data) throws -> Void) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var partial = Data()
        var skippingOversizedRow = false
        while let chunk = try handle.read(upToCount: 65_536), !chunk.isEmpty {
            var start = chunk.startIndex
            while let newline = chunk[start...].firstIndex(of: 10) {
                let part = chunk[start..<newline]
                if !skippingOversizedRow, part.count <= maxRowSize - partial.count {
                    partial.append(contentsOf: part)
                    if !partial.isEmpty { try visit(partial) }
                }
                partial.removeAll(keepingCapacity: true)
                skippingOversizedRow = false
                start = chunk.index(after: newline)
            }
            let tail = chunk[start...]
            if !skippingOversizedRow, tail.count <= maxRowSize - partial.count {
                partial.append(contentsOf: tail)
            } else {
                skippingOversizedRow = true
                partial.removeAll(keepingCapacity: true)
            }
        }
        // A row is committed by its line break. A torn last row may be present after an interruption.
    }

    private func encoded(_ row: Row) throws -> Data {
        var data = try encoder.encode(row)
        guard data.count <= Self.maxRowSize else { throw ArchiveError.invalidSample }
        data.append(10)
        return data
    }

    private func summary(_ header: Header, endedAt: Date?, sampleCount: Int, interrupted: Bool) -> RideArchiveSummary {
        RideArchiveSummary(id: header.id, startedAt: header.startedAt, endedAt: endedAt,
                           sampleCount: sampleCount, isInterrupted: interrupted)
    }

    private func storageDirectory(isDraft: Bool) -> URL {
        isDraft ? directory.appendingPathComponent("Drafts", isDirectory: true) : directory
    }

    private func indexURL(for id: UUID, isDraft: Bool) -> URL {
        storageDirectory(isDraft: isDraft).appendingPathComponent(id.uuidString).appendingPathExtension("index.json")
    }

    private func fileSize(_ url: URL) throws -> Int? {
        try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
    }

    private func cache(_ summary: RideArchiveSummary, size: Int?, isDraft: Bool) {
        guard let size, let bytes = try? encoder.encode(Index(fileSize: size, summary: summary)) else { return }
        try? bytes.write(to: indexURL(for: summary.id, isDraft: isDraft), options: Self.protected([.atomic]))
    }

    private static func protected(_ options: Data.WritingOptions) -> Data.WritingOptions {
        #if os(iOS)
        options.union(.completeFileProtectionUntilFirstUserAuthentication)
        #else
        options
        #endif
    }
}
