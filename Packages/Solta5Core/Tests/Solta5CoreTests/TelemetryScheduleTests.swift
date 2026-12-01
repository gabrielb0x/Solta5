import XCTest
@testable import Solta5Core

final class TelemetryScheduleTests: XCTestCase {
    private let speed = TelemetrySchedule.Target(siid: 2, piid: 1, interval: 0.6, rideInterval: 0.25)
    private let power = TelemetrySchedule.Target(siid: 1, piid: 6, interval: 0.6, rideInterval: 0.3)

    func testAnotherDueReadCanStartAsSoonAsThePreviousReadFinishes() throws {
        var schedule = TelemetrySchedule(priority: [speed, power], background: [])
        let first = try request(schedule, at: 100)
        schedule.finish(first, started: 100, finished: 100.08, outcome: .value)

        let second = try request(schedule, at: 100.08)
        XCTAssertEqual(Set([first.target.key, second.target.key]), Set([speed.key, power.key]))
    }

    func testSuccessfulReadSchedulesFromItsStart() throws {
        var schedule = TelemetrySchedule(priority: [speed], background: [])
        schedule.setRideMode(true, at: 100)
        let first = try request(schedule, at: 100)
        schedule.finish(first, started: 100, finished: 100.08, outcome: .value)

        XCTAssertEqual(schedule.next(at: 100.20), .listen(milliseconds: 40))
        XCTAssertEqual(try request(schedule, at: 100.251).target, speed)
    }

    func testBackgroundListenWindowStillStopsAtTheNextDueRead() throws {
        var schedule = TelemetrySchedule(priority: [speed], background: [])
        schedule.noteReport(siid: speed.siid, piid: speed.piid, at: 100)

        XCTAssertEqual(schedule.next(at: 100.10), .listen(milliseconds: 40))
        XCTAssertEqual(schedule.next(at: 100.10, maximumListenMilliseconds: 200), .listen(milliseconds: 200))
        let next = schedule.next(at: 100.80, maximumListenMilliseconds: 200)
        guard case .listen(let milliseconds) = next else { return XCTFail("Expected to wait for the backup read") }
        XCTAssertTrue((49...51).contains(milliseconds))
        XCTAssertEqual(try request(schedule, at: 100.851).target, speed)
    }

    func testReportDuringAReadPostponesOnlyTheMatchingWatchdog() throws {
        var schedule = TelemetrySchedule(priority: [speed, power], background: [])
        schedule.setRideMode(true, at: 100)
        let speedRead = try request(schedule, at: 100)
        XCTAssertEqual(speedRead.target, speed)
        schedule.noteReport(siid: speed.siid, piid: speed.piid, at: 100.05)
        schedule.finish(speedRead, started: 100, finished: 100.08, outcome: .value)

        let powerRead = try request(schedule, at: 100.08)
        XCTAssertEqual(powerRead.target, power)
        schedule.finish(powerRead, started: 100.08, finished: 100.16, outcome: .value)
        let nextPowerRead = try request(schedule, at: 100.381)
        XCTAssertEqual(nextPowerRead.target, power)
        schedule.finish(nextPowerRead, started: 100.381, finished: 100.46, outcome: .value)

        XCTAssertEqual(schedule.next(at: 100.56), .listen(milliseconds: 40))
        XCTAssertEqual(try request(schedule, at: 100.651).target, speed)
    }

    func testFastMissRetriesSoonAndGivesTheLinkMoreTime() throws {
        var schedule = TelemetrySchedule(priority: [speed], background: [])
        let initial = try request(schedule, at: 10)
        schedule.finish(initial, started: 10, finished: 10.48, outcome: .timeout)
        XCTAssertEqual(schedule.next(at: 10.60), .listen(milliseconds: 40))

        let retry = try request(schedule, at: 10.681)
        XCTAssertGreaterThan(retry.timeoutMs, initial.timeoutMs)
        schedule.finish(retry, started: 10.681, finished: 11.28, outcome: .timeout)
        XCTAssertEqual(schedule.next(at: 11.60), .listen(milliseconds: 40))

        let secondRetry = try request(schedule, at: 11.681)
        XCTAssertGreaterThan(secondRetry.timeoutMs, retry.timeoutMs)
        schedule.finish(secondRetry, started: 11.681, finished: 11.71, outcome: .value)
        let recovered = try request(schedule, at: 12.282)
        XCTAssertLessThan(recovered.timeoutMs, secondRetry.timeoutMs)
    }

    func testBackgroundReadGetsAChanceOnASaturatedLink() throws {
        let urgent = TelemetrySchedule.Target(siid: 2, piid: 1, interval: 0.01)
        let deferred = TelemetrySchedule.Target(siid: 4, piid: 5, interval: 60)
        var schedule = TelemetrySchedule(priority: [urgent], background: [deferred])
        schedule.setRideMode(true, at: 100)
        var now = 100.0

        for _ in 0..<10 {
            let read = try request(schedule, at: now)
            XCTAssertEqual(read.target, urgent)
            schedule.finish(read, started: now, finished: now + 0.08, outcome: .value)
            now += 0.08
        }

        let background = try request(schedule, at: now)
        XCTAssertEqual(background.target, deferred)
        schedule.finish(background, started: now, finished: now + 0.08, outcome: .value)
        XCTAssertEqual(try request(schedule, at: now + 0.08).target, urgent)
    }

    private func request(
        _ schedule: TelemetrySchedule,
        at timestamp: TimeInterval,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> TelemetrySchedule.Read {
        let next = schedule.next(at: timestamp)
        let read: TelemetrySchedule.Read?
        if case .request(let value) = next {
            read = value
        } else {
            read = nil
        }
        return try XCTUnwrap(read, "Expected a read, got \(next)", file: file, line: line)
    }
}
