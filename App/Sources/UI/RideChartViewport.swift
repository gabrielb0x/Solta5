import Foundation

/// Keeps the chart's window inside its recorded duration, independently of display zoom.
struct RideChartViewport: Hashable, Sendable {
    let duration: TimeInterval
    private(set) var start: TimeInterval = 0
    private(set) var span: TimeInterval

    init(duration: TimeInterval) {
        let validDuration = duration.isFinite ? max(1, duration) : 1
        self.duration = validDuration
        span = validDuration
    }

    var window: ClosedRange<TimeInterval> { start...min(duration, start + span) }
    private let minimumSpan: TimeInterval = 1
    var latestStart: TimeInterval { max(0, duration - span) }
    var canZoomIn: Bool { span > minimumSpan }
    var canZoomOut: Bool { span < duration }

    mutating func pan(to position: TimeInterval) {
        guard position.isFinite else { return }
        start = min(latestStart, max(0, position))
    }

    mutating func zoom(by factor: Double, around anchor: TimeInterval) {
        guard factor.isFinite, factor > 0, anchor.isFinite else { return }
        let fraction = min(1, max(0, (anchor - start) / span))
        let reference = start + fraction * span
        span = min(duration, max(minimumSpan, span / factor))
        pan(to: reference - fraction * span)
    }

    mutating func reset() {
        start = 0
        span = duration
    }
}
