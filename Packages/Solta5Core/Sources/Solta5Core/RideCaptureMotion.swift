import Foundation

/// Detects ride boundaries from the scooter's movement state, using speed only
/// when movement state is missing. All times are monotonic.
public struct RideCaptureMotion {
    public private(set) var isMoving = false
    private var lastStateAt: TimeInterval?
    private var speedCandidateAt: TimeInterval?
    private var stationarySince: TimeInterval?
    private var waitForStop = false

    public init() {}

    public var canStartRide: Bool { isMoving && !waitForStop }

    public mutating func noteState(_ value: Double, at now: TimeInterval) {
        guard now.isFinite, value == 0 || value == 2 else { return }
        lastStateAt = now
        speedCandidateAt = nil
        setMoving(value == 2, at: now)
    }

    public mutating func noteSpeed(kph: Double, at now: TimeInterval) {
        guard now.isFinite, kph.isFinite, kph >= 0,
              lastStateAt.map({ now - $0 > 6 }) ?? true else { return }
        if kph >= 2 {
            if let candidate = speedCandidateAt, now - candidate <= 4 {
                if now - candidate >= 0.3 { setMoving(true, at: now) }
            } else {
                speedCandidateAt = now
            }
        } else {
            speedCandidateAt = nil
            if kph <= 0.5 { setMoving(false, at: now) }
        }
    }

    public func shouldFinish(at now: TimeInterval) -> Bool {
        stationarySince.map { now - $0 >= 60 } ?? false
    }

    /// An explicit finish while moving should not restart the same ride on the next reading.
    public mutating func finishByRequest() {
        waitForStop = isMoving
    }

    private mutating func setMoving(_ moving: Bool, at now: TimeInterval) {
        isMoving = moving
        if moving {
            stationarySince = nil
        } else {
            stationarySince = stationarySince ?? now
            waitForStop = false
        }
    }
}
