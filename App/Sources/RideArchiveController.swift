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
    @Published private(set) var recordingState: RideRecordingState = .idle
    @Published private(set) var errorMessage: String?

    private enum Work: Sendable {
        case index, start(Date), append(RideTelemetrySample), checkpoint(Int?), stop(Date)
        case delete(UUID, CheckedContinuation<Void, Error>)
    }

    private enum ArchiveError: LocalizedError {
        case missingRide, deletingRide, storageBusy

        var errorDescription: String? {
            switch self {
            case .missingRide: "This saved ride could not be found."
            case .deletingRide: "This ride is being deleted."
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
    private var pendingDeletion: Set<UUID> = []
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
                        await self?.updateIndex(rides)
                    case .start(let date):
                        _ = try store.begin(at: date)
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
                        let rides = try store.summaries()
                        await self?.didStop(rides)
                    case .delete(let id, let completion):
                        try store.deleteRide(id: id)
                        await self?.didDelete(id)
                        completion.resume()
                    }
                } catch {
                    switch request {
                    case .index:
                        await self?.indexFailed(error)
                    case .delete(_, let completion):
                        completion.resume(throwing: error)
                    case .stop:
                        // Recover the durable portion if the footer or index could not be written.
                        store = RideArchiveStore(directory: location)
                        let rides = try? store.summaries()
                        await self?.didStop(rides)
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

    func start() {
        guard recordingState == .idle, worker != nil else { return }
        errorMessage = nil
        linkReady = true
        recordingState = .starting
        queue.yield(.start(Date()))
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

    func stop() {
        guard sessionOpen else { return }
        recordingState = .saving
        queue.yield(.stop(Date()))
    }

    func loadRide(id: UUID) async throws -> RideRecording {
        let summary = try savedRide(id: id)
        let location = directory
        let loader = Task.detached(priority: .utility) {
            let store = RideArchiveStore(directory: location)
            var samples: [RideTelemetrySample] = []
            try store.readSamples(in: id) { sample in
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
        _ = try savedRide(id: id)
        return recording
    }

    func deleteRide(id: UUID) async throws {
        _ = try savedRide(id: id)
        pendingDeletion.insert(id)
        defer { pendingDeletion.remove(id) }
        try await withCheckedThrowingContinuation { (completion: CheckedContinuation<Void, Error>) in
            if case .terminated = queue.yield(.delete(id, completion)) {
                completion.resume(throwing: ArchiveError.missingRide)
            }
        }
    }

    func exportRide(id: UUID) async throws -> URL {
        let summary = try savedRide(id: id)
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
            _ = try savedRide(id: id)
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

    private func savedRide(id: UUID) throws -> RideArchiveSummary {
        guard !pendingDeletion.contains(id) else { throw ArchiveError.deletingRide }
        guard let summary = recordings.first(where: { $0.id == id }) else { throw ArchiveError.missingRide }
        return summary
    }

    private func didDelete(_ id: UUID) {
        recordings.removeAll { $0.id == id }
    }

    private func updateIndex(_ rides: [RideArchiveSummary]) {
        indexPending = false
        if recordings != rides { recordings = rides }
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

    private func didStop(_ rides: [RideArchiveSummary]?) {
        if let rides { recordings = rides }
        recordingState = .idle
        linkReady = false
    }

    private func displayError(_ error: Error) { errorMessage = L10n.text(error.localizedDescription) }

    private func handleWriteFailure(_ error: Error) {
        linkReady = false
        displayError(error)
        // The stop work follows any queued samples and returns to idle after recovery.
        stop()
    }
}
