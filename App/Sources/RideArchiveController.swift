import Combine
import Foundation
import Solta5Core

enum RideRecordingState: Equatable {
    case idle, starting, recording, paused, saving
}

struct RideRecording: Sendable {
    let summary: RideArchiveSummary
    let samples: [RideTelemetrySample]
}

/// Serializes file writes outside the main actor while keeping record/stop order.
@MainActor
final class RideArchiveController: ObservableObject {
    @Published private(set) var recordings: [RideArchiveSummary] = []
    @Published private(set) var drafts: [RideArchiveSummary] = []
    @Published private(set) var recordingState: RideRecordingState = .idle
    @Published private(set) var errorMessage: String?

    private enum Work: Sendable {
        case index, start(Date), append(RideTelemetrySample), checkpoint(Int?), stop(Date)
        case delete(UUID, Bool, CheckedContinuation<Void, Error>)
        case save(UUID, CheckedContinuation<Void, Error>)
    }

    private enum ArchiveError: LocalizedError {
        case missingRide, changingRide, storageBusy

        var errorDescription: String? {
            switch self {
            case .missingRide: "This saved ride could not be found."
            case .changingRide: "This ride is already being updated."
            case .storageBusy: "Recording stopped because the phone could not save readings fast enough."
            }
        }
    }

    private let directory: URL
    private let queue: AsyncStream<Work>.Continuation
    private var worker: Task<Void, Never>?
    private var linkReady = false
    private var queuedSamples = 0
    private var indexPending = false
    private var pendingChanges: Set<UUID> = []
    private var checkpointSequence = 0
    private var checkpointCallbacks: [Int: () -> Void] = [:]

    init(directory location: URL) {
        directory = location
        let (work, continuation) = AsyncStream<Work>.makeStream()
        queue = continuation
        worker = Task.detached(priority: .utility) { [weak self] in
            var store = RideArchiveStore(directory: location)
            var accepting = false
            for await request in work {
                do {
                    switch request {
                    case .index:
                        let rides = try store.summaries()
                        let drafts = try Self.recentDrafts(in: store)
                        await self?.updateIndex(rides, drafts: drafts)
                    case .start(let date):
                        _ = try store.begin(at: date, asDraft: true)
                        accepting = true
                        await self?.didStart()
                    case .append(let sample):
                        if accepting { try store.append(sample) }
                        await self?.sampleWritten()
                    case .checkpoint(let id):
                        if accepting { try store.checkpoint() }
                        await self?.checkpointFinished(id)
                    case .stop(let date):
                        accepting = false
                        _ = try store.finish(at: date)
                        let drafts = try Self.recentDrafts(in: store)
                        await self?.didStop(drafts)
                    case .delete(let id, let isDraft, let completion):
                        try store.deleteRide(id: id, isDraft: isDraft)
                        await self?.didDelete(id, isDraft: isDraft)
                        completion.resume()
                    case .save(let id, let completion):
                        let saved = try store.saveDraft(id: id)
                        await self?.didSave(saved)
                        completion.resume()
                    }
                } catch {
                    switch request {
                    case .index:
                        await self?.indexFailed(error)
                    case .delete(_, _, let completion), .save(_, let completion):
                        completion.resume(throwing: error)
                    case .stop:
                        // Recover the durable portion if the footer or index could not be written.
                        store = RideArchiveStore(directory: location)
                        let drafts = try? Self.recentDrafts(in: store)
                        await self?.didStop(drafts)
                        await self?.displayError(error)
                    case .start, .append, .checkpoint:
                        accepting = false
                        // Release the old handle without a footer. The index recovers its complete rows.
                        store = RideArchiveStore(directory: location)
                        if case .append = request { await self?.sampleWritten() }
                        if case .checkpoint(let id) = request { await self?.checkpointFinished(id) }
                        await self?.handleWriteFailure(error)
                    }
                }
            }
        }
        refresh()
    }

    deinit {
        queue.finish()
        worker?.cancel()
    }

    var sessionOpen: Bool {
        recordingState == .starting || recordingState == .recording || recordingState == .paused
    }

    var acceptsSamples: Bool { sessionOpen && linkReady }

    @discardableResult
    func start(at date: Date = Date(), preRoll: [RideTelemetrySample] = []) -> Bool {
        guard recordingState == .idle, worker != nil else { return false }
        errorMessage = nil
        linkReady = true
        recordingState = .starting
        queue.yield(.start(date))
        for sample in preRoll { record(sample) }
        return true
    }

    func refresh() {
        guard !indexPending else { return }
        indexPending = true
        queue.yield(.index)
    }

    func setLinkReady(_ ready: Bool) {
        linkReady = ready
        if recordingState == .recording || recordingState == .paused {
            recordingState = ready ? .recording : .paused
        }
        if !ready { checkpoint() }
    }

    func record(_ sample: RideTelemetrySample) {
        guard acceptsSamples else { return }
        // A storage stall should stop the ride instead of silently dropping samples or retaining an unlimited queue.
        guard queuedSamples < 8_192 else {
            displayError(ArchiveError.storageBusy)
            stop()
            return
        }
        queuedSamples += 1
        queue.yield(.append(sample))
    }

    func checkpoint(completion: (() -> Void)? = nil) {
        guard sessionOpen || recordingState == .saving else {
            completion?()
            return
        }
        let callbackID = completion.map { callback in
            checkpointSequence += 1
            checkpointCallbacks[checkpointSequence] = callback
            return checkpointSequence
        }
        queue.yield(.checkpoint(callbackID))
    }

    func stop(at date: Date = Date()) {
        guard sessionOpen else { return }
        recordingState = .saving
        queue.yield(.stop(date))
    }

    func loadRide(id: UUID, isDraft: Bool = false) async throws -> RideRecording {
        let summary = try ride(id: id, isDraft: isDraft)
        let location = directory
        let loader = Task.detached(priority: .utility) {
            let store = RideArchiveStore(directory: location)
            var samples: [RideTelemetrySample] = []
            try store.readSamples(in: id, isDraft: isDraft) { sample in
                try Task.checkCancellation()
                samples.append(sample)
            }
            return RideRecording(summary: summary, samples: samples)
        }
        let recording = try await withTaskCancellationHandler {
            try await loader.value
        } onCancel: {
            loader.cancel()
        }
        _ = try ride(id: id, isDraft: isDraft)
        return recording
    }

    func deleteRide(id: UUID, isDraft: Bool = false) async throws {
        try await changeRide(id: id, isDraft: isDraft) { .delete(id, isDraft, $0) }
    }

    func saveDraft(id: UUID) async throws {
        try await changeRide(id: id, isDraft: true) { .save(id, $0) }
    }

    private func changeRide(id: UUID, isDraft: Bool, _ work: (CheckedContinuation<Void, Error>) -> Work) async throws {
        _ = try ride(id: id, isDraft: isDraft)
        pendingChanges.insert(id)
        defer { pendingChanges.remove(id) }
        try await withCheckedThrowingContinuation { (completion: CheckedContinuation<Void, Error>) in
            if case .terminated = queue.yield(work(completion)) {
                completion.resume(throwing: ArchiveError.missingRide)
            }
        }
    }

    func exportRide(id: UUID) async throws -> URL {
        let summary = try ride(id: id, isDraft: false)
        let location = directory
        let exporter = Task.detached(priority: .utility) {
            let fileManager = FileManager.default
            let exportDirectory = fileManager.temporaryDirectory
                .appendingPathComponent("Solta5 Ride Exports", isDirectory: true)
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withFullDate]
            let date = formatter.string(from: summary.startedAt)
            let suffix = summary.id.uuidString.prefix(8).lowercased()
            let destination = exportDirectory.appendingPathComponent("Solta5-\(date)-\(suffix).zip")
            do {
                try Task.checkCancellation()
                try fileManager.createDirectory(at: exportDirectory, withIntermediateDirectories: true)
                #if os(iOS)
                let protection: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.complete]
                try fileManager.setAttributes(protection, ofItemAtPath: exportDirectory.path)
                #endif
                let store = RideArchiveStore(directory: location)
                try RideArchiveExport.write(summary: summary, to: destination) { visit in
                    try store.readSamples(in: id) { sample in
                        try Task.checkCancellation()
                        try visit(sample)
                    }
                }
                #if os(iOS)
                try fileManager.setAttributes(protection, ofItemAtPath: destination.path)
                #endif
                try Task.checkCancellation()
                return destination
            } catch {
                Self.removeExport(destination)
                throw error
            }
        }
        let destination = try await withTaskCancellationHandler {
            try await exporter.value
        } onCancel: {
            exporter.cancel()
        }
        do {
            try Task.checkCancellation()
            _ = try ride(id: id, isDraft: false)
            return destination
        } catch {
            Self.removeExport(destination)
            throw error
        }
    }

    nonisolated static func removeExport(_ url: URL) {
        let folder = url.deletingLastPathComponent()
        guard UUID(uuidString: folder.lastPathComponent) != nil,
              folder.deletingLastPathComponent().lastPathComponent == "Solta5 Ride Exports" else { return }
        try? FileManager.default.removeItem(at: folder)
    }

    private func ride(id: UUID, isDraft: Bool) throws -> RideArchiveSummary {
        guard !pendingChanges.contains(id) else { throw ArchiveError.changingRide }
        guard let summary = (isDraft ? drafts : recordings).first(where: { $0.id == id }) else {
            throw ArchiveError.missingRide
        }
        return summary
    }

    private func didDelete(_ id: UUID, isDraft: Bool) {
        if isDraft { drafts.removeAll { $0.id == id } }
        else { recordings.removeAll { $0.id == id } }
    }

    private func didSave(_ ride: RideArchiveSummary) {
        drafts.removeAll { $0.id == ride.id }
        recordings.removeAll { $0.id == ride.id }
        let endedAt = ride.endedAt ?? ride.startedAt
        let index = recordings.firstIndex { ($0.endedAt ?? $0.startedAt) < endedAt } ?? recordings.endIndex
        recordings.insert(ride, at: index)
    }

    private func updateIndex(_ rides: [RideArchiveSummary], drafts recent: [RideArchiveSummary]) {
        indexPending = false
        if recordings != rides { recordings = rides }
        if drafts != recent { drafts = recent }
    }

    private func indexFailed(_ error: Error) {
        indexPending = false
        displayError(error)
    }

    private func didStart() {
        if recordingState == .starting { recordingState = linkReady ? .recording : .paused }
    }

    private func sampleWritten() { queuedSamples -= 1 }

    private func checkpointFinished(_ id: Int?) {
        if let id { checkpointCallbacks.removeValue(forKey: id)?() }
    }

    private func didStop(_ recent: [RideArchiveSummary]?) {
        if let recent, drafts != recent { drafts = recent }
        recordingState = .idle
        linkReady = false
    }

    private func displayError(_ error: Error) { errorMessage = L10n.text(error.localizedDescription) }

    nonisolated private static func recentDrafts(in store: RideArchiveStore) throws -> [RideArchiveSummary] {
        try store.pruneDrafts(olderThan: Date().addingTimeInterval(-7 * 86_400), keepingAtMost: 12)
    }

    private func handleWriteFailure(_ error: Error) {
        linkReady = false
        displayError(error)
        // The stop work follows any queued samples and returns to idle after recovery.
        stop()
    }
}
