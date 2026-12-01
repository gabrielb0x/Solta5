import Foundation
import XCTest
@testable import Solta5Core

final class ChartSmoothingTests: XCTestCase {
    func testCenteredAndCausalWindowsUseSecondsAndPreservePointOrder() throws {
        let points = [point(0, 0), point(1, 10), point(2, 20)]
        let centered = ChartSmoothing.values(for: points, window: 2, maximumGap: 2)
        let causal = ChartSmoothing.values(for: points, window: 2, maximumGap: 2, mode: .causal)
        try assertValues(centered, [5, 10, 15])
        try assertValues(causal, [0, 5, 10])

        let oldPoints = Array(points.prefix(2))
        let oldCausal = ChartSmoothing.values(for: oldPoints, window: 2, maximumGap: 2, mode: .causal)
        let futureChanged = ChartSmoothing.values(for: oldPoints + [point(2, .greatestFiniteMagnitude)],
                                                  window: 2, maximumGap: 2, mode: .causal)
        try assertValues(Array(futureChanged.prefix(2)), oldCausal)
    }

    func testBriefBurstsAreWeightedByDurationAndTrimmed() throws {
        let burst = (0..<100).map { point(10 + Double($0) / 1000, -.greatestFiniteMagnitude) }
        let points = [point(0, 42), point(9.95, 42)] + burst + [point(10.15, 42), point(20, 42)]
        let smoothed = ChartSmoothing.values(for: points, window: 20, maximumGap: 10)
        try assertValues(smoothed, [Double?](repeating: 42, count: points.count))
    }

    func testGapsMissingValuesAndUnorderedTimesBreakSmoothing() throws {
        let points = [
            point(0, 0), point(1, 0), point(9, 10),
            point(9.25, 30, segment: 1), point(9.5, 30, segment: 1),
            point(10, nil, segment: 1), point(11, 40, segment: 1),
            point(11, 60, segment: 1), point(8, 80, segment: 1),
            point(.nan, 91), point(9, .infinity), point(9, 100),
        ]
        let expected: [Double?] = [0, 0, 10, 30, 30, nil, 40, 60, 80, nil, nil, 100]
        for mode: ChartSmoothing.Mode in [.centered, .causal] {
            try assertValues(ChartSmoothing.values(for: points, window: 10, maximumGap: 2, mode: mode), expected)
        }
    }

    func testDisjointWindowsAndDisabledSmoothing() throws {
        let points = [point(0, 4), point(5, 8), point(10, 12)]
        try assertValues(ChartSmoothing.values(for: points, window: 2, maximumGap: 5), [4, 8, 12])
        try assertValues(ChartSmoothing.values(for: points, window: 2, maximumGap: 5, mode: .causal), [4, 8, 12])
        try assertValues(ChartSmoothing.values(for: points, window: 0, maximumGap: 1), [4, 8, 12])
        try assertValues(ChartSmoothing.values(for: points, window: 10, maximumGap: .nan), [4, 8, 12])
    }

    func testSlidingWindowsMatchReferenceForUnevenCadence() throws {
        var time: TimeInterval = 0
        let points = (0..<200).map { index -> ChartSmoothing.Point in
            time += Double((index * 17) % 31 + 1) / 70
            return point(time, Double((index * 11) % 23 - 5))
        }
        for mode: ChartSmoothing.Mode in [.centered, .causal] {
            let values = ChartSmoothing.values(for: points, window: 5, maximumGap: 1, mode: mode)
            let expected = referenceValues(for: points, window: 5, mode: mode)
            try assertValues(values, expected)
        }
    }

    private func referenceValues(
        for points: [ChartSmoothing.Point], window: TimeInterval, mode: ChartSmoothing.Mode
    ) -> [Double?] {
        let edges = [points[0].time] + zip(points, points.dropFirst()).map { ($0.time + $1.time) / 2 }
            + [points[points.count - 1].time]
        return points.map { point in
            let lower = max(edges[0], point.time - (mode == .centered ? window / 2 : window))
            let upper = min(edges[edges.count - 1], point.time + (mode == .centered ? window / 2 : 0))
            let width = upper - lower
            guard width > 0 else { return point.value }
            let weighted = points.indices.map { index in
                (value: points[index].value ?? 0,
                 weight: max(0, min(upper, edges[index + 1]) - max(lower, edges[index])))
            }.sorted { $0.value < $1.value }

            var cumulative = 0.0
            var integral = 0.0
            for entry in weighted {
                let includedWeight = min(width * 0.8, cumulative + entry.weight) - max(width * 0.2, cumulative)
                integral += max(0, includedWeight) * entry.value
                cumulative += entry.weight
            }
            return integral / (width * 0.6)
        }
    }

    private func point(_ time: TimeInterval, _ value: Double?, segment: Int = 0) -> ChartSmoothing.Point {
        ChartSmoothing.Point(time: time, value: value, segment: segment)
    }

    private func assertValues(
        _ values: [Double?], _ expected: [Double?], file: StaticString = #filePath, line: UInt = #line
    ) throws {
        XCTAssertEqual(values.count, expected.count, file: file, line: line)
        for (value, target) in zip(values, expected) {
            if let target {
                XCTAssertEqual(try XCTUnwrap(value, file: file, line: line), target, accuracy: 1e-8,
                               file: file, line: line)
            } else {
                XCTAssertNil(value, file: file, line: line)
            }
        }
    }
}
