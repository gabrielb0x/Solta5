import Foundation

/// Schedules one telemetry request at a time against a monotonic clock.
public struct TelemetrySchedule {
    public struct Target: Equatable {
        public let siid: Int
        public let piid: Int
        let interval: TimeInterval
        let rideInterval: TimeInterval

        public init(siid: Int, piid: Int, interval: TimeInterval, rideInterval: TimeInterval? = nil) {
            self.siid = siid
            self.piid = piid
            self.interval = interval
            self.rideInterval = rideInterval ?? interval
        }

        public var key: String { "\(siid).\(piid)" }
    }

    public struct Read: Equatable {
        public let target: Target
        public let timeoutMs: Int
        let index: Int
        let priority: Bool
    }

    public enum Next: Equatable {
        case request(Read)
        case listen(milliseconds: Int)
    }

    public enum Outcome { case value, unavailable, timeout }

    private struct Entry {
        let target: Target
        var due: TimeInterval = 0
        var lastReport: TimeInterval?
        var consecutiveMisses = 0
    }

    private var priority: [Entry]
    private var background: [Entry]
    private var priorityBurst = 0
    private var rideMode = false
    private var roundTrip: TimeInterval = 0.09
    private var variation: TimeInterval = 0.045

    public init(priority: [Target], background: [Target]) {
        self.priority = priority.map { Entry(target: $0) }
        self.background = background.map { Entry(target: $0) }
    }

    public mutating func setRideMode(_ riding: Bool, at now: TimeInterval) {
        guard riding != rideMode else { return }
        rideMode = riding
        for i in priority.indices where priority[i].consecutiveMisses == 0 {
            priority[i].due = min(priority[i].due, now + interval(for: priority[i].target))
        }
    }

    public mutating func refreshBackground(at now: TimeInterval) {
        for i in background.indices { background[i].due = now }
    }

    public mutating func noteReport(siid: Int, piid: Int, at now: TimeInterval) {
        guard let i = priority.firstIndex(where: { $0.target.siid == siid && $0.target.piid == piid }) else { return }
        priority[i].lastReport = now
        priority[i].consecutiveMisses = 0
        priority[i].due = now + reportLease(for: priority[i].target)
    }

    public func next(at now: TimeInterval, maximumListenMilliseconds: Int = 40) -> Next {
        let urgent = Self.earliest(in: priority)
        let deferred = Self.earliest(in: background)
        let urgentDue = urgent.map { priority[$0].due } ?? .infinity
        let deferredDue = deferred.map { background[$0].due } ?? .infinity

        // A background read can use slack, or take an occasional turn on a saturated link.
        let slack = roundTrip + variation + 0.015
        let burstLimit = rideMode ? 10 : 5
        if let i = deferred, deferredDue <= now,
           (urgentDue - now >= slack || priorityBurst >= burstLimit || urgent == nil) {
            return .request(makeRead(index: i, priority: false))
        }
        if let i = urgent, urgentDue <= now { return .request(makeRead(index: i, priority: true)) }

        let next = deferredDue > now ? min(urgentDue, deferredDue) : urgentDue
        let listenLimit = max(1, maximumListenMilliseconds)
        let wait = min(TimeInterval(listenLimit) / 1000, max(0.001, next - now))
        return .listen(milliseconds: Int((wait * 1000).rounded(.up)))
    }

    public mutating func finish(_ read: Read, started: TimeInterval, finished: TimeInterval, outcome: Outcome) {
        if outcome != .timeout {
            let elapsed = max(0.001, finished - started)
            variation += 0.25 * (abs(elapsed - roundTrip) - variation)
            roundTrip += 0.20 * (elapsed - roundTrip)
        }

        var entry = read.priority ? priority[read.index] : background[read.index]
        let delay = interval(for: entry.target)
        if read.priority {
            switch outcome {
            case .value:
                entry.consecutiveMisses = 0
                entry.due = started + delay
            case .unavailable:
                entry.consecutiveMisses = 0
                entry.due = finished + max(delay, 8)
            case .timeout:
                entry.consecutiveMisses = min(entry.consecutiveMisses + 1, 4)
                let retry = 0.2 * Double(1 << (entry.consecutiveMisses - 1))
                entry.due = finished + retry
            }
            if let report = entry.lastReport, report >= started {
                entry.due = max(entry.due, report + reportLease(for: entry.target))
                entry.consecutiveMisses = 0
            }
            priority[read.index] = entry
            priorityBurst = min(priorityBurst + 1, 10)
        } else {
            entry.due = started + delay
            background[read.index] = entry
            priorityBurst = 0
        }
    }

    private func interval(for target: Target) -> TimeInterval {
        rideMode ? target.rideInterval : target.interval
    }

    private func reportLease(for target: Target) -> TimeInterval {
        max(interval(for: target), rideMode ? 0.60 : 0.85)
    }

    private func makeRead(index: Int, priority fast: Bool) -> Read {
        let entry = fast ? priority[index] : background[index]
        // Preserve time for slow links and permit a longer budget after consecutive losses.
        let budget = 2 * roundTrip + 4 * variation + 0.12 + Double(entry.consecutiveMisses) * 0.12
        let timeout = min(fast ? 1.2 : 1.4, max(fast ? 0.35 : 0.55, budget))
        return Read(target: entry.target, timeoutMs: Int((timeout * 1000).rounded(.up)), index: index, priority: fast)
    }

    private static func earliest(in entries: [Entry]) -> Int? {
        entries.indices.min { entries[$0].due < entries[$1].due }
    }
}
