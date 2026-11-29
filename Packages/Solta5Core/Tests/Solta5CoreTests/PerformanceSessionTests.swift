import XCTest
@testable import Solta5Core

final class PerformanceSessionTests: XCTestCase {
    func testPeaksIncludeReadingsBetweenChartPoints() {
        var session = PerformanceSession()
        session.begin(at: 10)
        XCTAssertTrue(session.record(batteryWatts: 75, averageSpeedKph: 8, temperatureRiseCelsius: 0, at: 10))
        XCTAssertFalse(session.record(batteryWatts: -220, averageSpeedKph: 12, temperatureRiseCelsius: 2, at: 10.3))
        XCTAssertTrue(session.record(batteryWatts: 100, averageSpeedKph: 10, temperatureRiseCelsius: 1, at: 11))

        XCTAssertEqual(session.snapshot.peakBatteryWatts, 220)
        XCTAssertEqual(session.snapshot.peakAverageSpeedKph, 12)
        XCTAssertEqual(session.snapshot.peakTemperatureRiseCelsius, 2)
        XCTAssertEqual(session.snapshot.samples.map(\.batteryWatts), [75, 100])
    }

    func testHistoryRetainsOnlyTheLatestTwoMinutes() {
        var session = PerformanceSession()
        session.begin(at: 0)
        for second in 0...250 {
            session.record(batteryWatts: second == 0 ? 600 : 90, averageSpeedKph: nil,
                           temperatureRiseCelsius: nil, at: Double(second))
        }

        XCTAssertEqual(session.snapshot.samples.count, 121)
        XCTAssertEqual(session.snapshot.samples.first?.elapsedSeconds, 130)
        XCTAssertEqual(session.snapshot.samples.last?.elapsedSeconds, 250)
        XCTAssertEqual(session.snapshot.peakBatteryWatts, 600)
    }

    func testMissingAndInvalidValuesDoNotProduceSyntheticMeasurements() {
        var session = PerformanceSession()
        session.begin(at: 50)
        XCTAssertFalse(session.record(batteryWatts: .nan, averageSpeedKph: -5,
                                      temperatureRiseCelsius: .infinity, at: 50))
        XCTAssertTrue(session.record(batteryWatts: 0, averageSpeedKph: 0, temperatureRiseCelsius: nil, at: 51))
        XCTAssertTrue(session.record(batteryWatts: 80, averageSpeedKph: 3, temperatureRiseCelsius: 1.2, at: 56))

        XCTAssertEqual(session.snapshot.samples.map(\.elapsedSeconds), [1, 2, 6])
        XCTAssertNil(session.snapshot.samples[1].batteryWatts)
        XCTAssertNil(session.snapshot.samples[1].averageSpeedKph)
        XCTAssertNil(session.snapshot.samples[1].temperatureRiseCelsius)
        XCTAssertFalse(session.record(batteryWatts: 900, averageSpeedKph: nil, temperatureRiseCelsius: nil, at: 55))
        XCTAssertEqual(session.snapshot.peakBatteryWatts, 80)
    }

    func testFinishedSessionStaysAvailableUntilNextConnection() {
        var session = PerformanceSession()
        session.begin(at: 20)
        session.record(batteryWatts: 100, averageSpeedKph: nil, temperatureRiseCelsius: nil, at: 21)
        session.finish(at: 22)

        XCTAssertFalse(session.record(batteryWatts: 500, averageSpeedKph: nil, temperatureRiseCelsius: nil, at: 24))
        XCTAssertEqual(session.snapshot.elapsedSeconds, 2)
        XCTAssertEqual(session.snapshot.peakBatteryWatts, 100)
        session.begin(at: 30)
        XCTAssertEqual(session.snapshot, PerformanceSnapshot())
    }
}
