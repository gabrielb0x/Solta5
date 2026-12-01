import Foundation

/// Time-weighted smoothing for chart presentation. Keep the original points for inspection and export.
public enum ChartSmoothing {
    public struct Point: Equatable, Sendable {
        public let time: TimeInterval
        public let value: Double?
        public let segment: Int

        public init(time: TimeInterval, value: Double?, segment: Int = 0) {
            self.time = time
            self.value = value
            self.segment = segment
        }
    }

    public enum Mode: Equatable, Sendable {
        case centered
        case causal
    }

    /// Returns one display value per input point. Centered windows extend half their width in
    /// each direction. Causal windows use the latest full width ending at the current point.
    /// Invalid readings, timestamps that repeat or go backwards, segment changes, and gaps
    /// larger than `maximumGap` break the signal. Invalid settings leave finite readings raw.
    public static func values(
        for points: [Point], window: TimeInterval, maximumGap: TimeInterval, mode: Mode = .centered
    ) -> [Double?] {
        let before = mode == .centered ? window / 2 : window
        let after = mode == .centered ? window / 2 : 0
        var result = [Double?](repeating: nil, count: points.count)
        var run: [Sample] = []
        let canSmooth = window.isFinite && before > 0 && maximumGap.isFinite && maximumGap > 0

        for (index, point) in points.enumerated() {
            guard point.time.isFinite, let value = point.value, value.isFinite else {
                smooth(run, before: before, after: after, into: &result)
                run.removeAll(keepingCapacity: true)
                continue
            }
            result[index] = value
            guard canSmooth else { continue }
            if let last = run.last {
                let gap = point.time - last.time
                if last.segment != point.segment || gap <= 0 || gap > maximumGap ||
                    !(point.time - run[0].time).isFinite {
                    smooth(run, before: before, after: after, into: &result)
                    run.removeAll(keepingCapacity: true)
                }
            }
            run.append(Sample(index: index, time: point.time, value: value, segment: point.segment))
        }
        smooth(run, before: before, after: after, into: &result)
        return result
    }

    private struct Sample {
        let index: Int
        let time: TimeInterval
        let value: Double
        let segment: Int
    }

    private static func smooth(
        _ run: [Sample], before: TimeInterval, after: TimeInterval, into result: inout [Double?]
    ) {
        guard run.count > 1, let first = run.first, let last = run.last else { return }

        // A reading represents the time between its midpoints with adjacent readings.
        // Weighting by those durations avoids favoring bursts of closely spaced samples.
        var edges = [0.0]
        edges.reserveCapacity(run.count + 1)
        var previous = 0.0
        for sample in run.dropFirst() {
            let time = sample.time - first.time
            edges.append(previous + (time - previous) / 2)
            previous = time
        }
        let duration = last.time - first.time
        edges.append(duration)

        var ranks = [Int](repeating: 0, count: run.count)
        var sortedValues: [Double] = []
        for index in run.indices.sorted(by: { run[$0].value < run[$1].value }) {
            let value = run[index].value
            if sortedValues.last != value { sortedValues.append(value) }
            ranks[index] = sortedValues.count - 1
        }
        guard sortedValues.count > 1 else { return }

        // Keep the entire window's weight at most 1/4 to leave headroom for
        // integrals even for readings near the limits of Double.
        let weightPerSecond = 0.25 / max(1, before + after)
        var distribution = Distribution(values: sortedValues)
        var left = Cursor()
        var right = Cursor()

        for sample in run {
            let time = sample.time - first.time
            let lower = max(0, time - before)
            let upper = min(duration, time + after)
            let width = (upper - lower) * weightPerSecond
            guard width > 0 else { continue }
            left.advance(to: min(lower, right.time), edges: edges, ranks: ranks,
                         weight: -weightPerSecond, distribution: &distribution)
            if lower > right.time {
                right.advance(to: lower, edges: edges, ranks: ranks, weight: 0, distribution: &distribution)
                left = right
            }
            right.advance(to: upper, edges: edges, ranks: ranks,
                          weight: weightPerSecond, distribution: &distribution)

            // Average the middle 60% of the signal's duration. A brief spike has
            // limited influence while steady changes carry through the window.
            let trim = width * 0.2
            let middle = width - 2 * trim
            let mean = distribution.integral(from: trim, to: width - trim) / middle
            if mean.isFinite {
                result[sample.index] = mean
            }
        }
    }

    private struct Cursor {
        var time: TimeInterval = 0
        var cell = 0

        mutating func advance(
            to bound: TimeInterval, edges: [TimeInterval], ranks: [Int], weight: Double,
            distribution: inout Distribution
        ) {
            while time < bound, cell < ranks.count {
                let end = min(bound, edges[cell + 1])
                if weight != 0 { distribution.add((end - time) * weight, at: ranks[cell]) }
                time = end
                if time == edges[cell + 1] { cell += 1 }
            }
        }
    }

    /// Tree of durations and value integrals in increasing value order.
    /// Each update and trimmed integral takes O(log n) regardless of window width.
    private struct Distribution {
        let values: [Double]
        let leafStart: Int
        var durations: [Double]
        var integrals: [Double]

        init(values: [Double]) {
            self.values = values
            leafStart = 1 << (Int.bitWidth - (values.count - 1).leadingZeroBitCount)
            durations = [Double](repeating: 0, count: leafStart * 2)
            integrals = durations
        }

        mutating func add(_ duration: Double, at rank: Int) {
            var index = leafStart + rank
            durations[index] = max(0, durations[index] + duration)
            integrals[index] = durations[index] * values[rank]
            while index > 1 {
                index /= 2
                durations[index] = durations[2 * index] + durations[2 * index + 1]
                integrals[index] = integrals[2 * index] + integrals[2 * index + 1]
            }
        }

        func integral(from lower: Double, to upper: Double, at index: Int = 1) -> Double {
            let duration = durations[index]
            guard lower < upper, lower < duration, upper > 0 else { return 0 }
            if lower <= 0, upper >= duration { return integrals[index] }
            if index >= leafStart {
                return (min(duration, upper) - max(0, lower)) * values[index - leafStart]
            }
            let left = index * 2
            let leftDuration = durations[left]
            return integral(from: lower, to: upper, at: left)
                + integral(from: lower - leftDuration, to: upper - leftDuration, at: left + 1)
        }
    }
}
