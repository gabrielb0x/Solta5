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
    }

    private enum ArchiveError: LocalizedError {
        case missingRide, storageBusy

        var errorDescription: String? {
            switch self {
            case .missingRide: "This saved ride could not be found."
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
                    }
                } catch {
                    switch request {
                    case .index:
                        await self?.indexFailed(error)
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
        guard let summary = recordings.first(where: { $0.id == id }) else { throw ArchiveError.missingRide }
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
        return try await withTaskCancellationHandler {
            try await loader.value
        } onCancel: {
            loader.cancel()
        }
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

    private func displayError(_ error: Error) { errorMessage = error.localizedDescription }

    private func handleWriteFailure(_ error: Error) {
        linkReady = false
        displayError(error)
        // The stop work follows any queued samples and returns to idle after recovery.
        stop()
    }
}
