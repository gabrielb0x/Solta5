import XCTest
@testable import Solta5Core

final class RideCaptureMotionTests: XCTestCase {
    func testStopsOnlyAfterAContinuousMinuteOfStationaryTime() {
        var motion = RideCaptureMotion()
        motion.noteState(1, at: 0)
        XCTAssertFalse(motion.canStartRide)
        motion.noteState(2, at: 1)
        XCTAssertTrue(motion.canStartRide)
        XCTAssertFalse(motion.shouldFinish(at: 100))

        motion.noteState(0, at: 10)
        XCTAssertFalse(motion.shouldFinish(at: 69.9))
        motion.noteState(2, at: 40)
        XCTAssertFalse(motion.shouldFinish(at: 70))
        motion.noteState(0, at: 75)
        motion.noteState(0, at: 134)
        XCTAssertTrue(motion.shouldFinish(at: 135))
    }

    func testSpeedFallbackNeedsMoreThanOneReadingAndDefersToRecentScooterState() {
        var motion = RideCaptureMotion()
        motion.noteState(0, at: 1)
        motion.noteSpeed(kph: 10, at: 5)
        motion.noteSpeed(kph: 10, at: 6)
        XCTAssertFalse(motion.canStartRide)

        motion.noteSpeed(kph: 10, at: 8)
        motion.noteSpeed(kph: 10, at: 8.1)
        XCTAssertFalse(motion.canStartRide)
        motion.noteSpeed(kph: 10, at: 8.5)
        XCTAssertTrue(motion.canStartRide)
        motion.noteSpeed(kph: 0, at: 9)
        XCTAssertTrue(motion.shouldFinish(at: 69))
    }

    func testFinishingWhileMovingDoesNotRestartUntilAnotherDeparture() {
        var motion = RideCaptureMotion()
        motion.noteState(2, at: 10)
        motion.finishByRequest()
        motion.noteState(2, at: 11)
        XCTAssertFalse(motion.canStartRide)
        motion.noteState(0, at: 15)
        motion.noteState(2, at: 16)
        XCTAssertTrue(motion.canStartRide)
    }
}
