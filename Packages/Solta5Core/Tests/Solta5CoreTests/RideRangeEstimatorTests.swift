import XCTest
@testable import Solta5Core

final class RideRangeEstimatorTests: XCTestCase {
    func testWaitsForWarmupAndEstimatesFromObservedOdometerAndBatteryPower() throws {
        var ride = Ride()
        ride.record(0...45)
        XCTAssertNil(ride.estimate())
        ride.record(46...100)
        let value = try XCTUnwrap(ride.estimate())
        XCTAssertEqual(value.wattHoursPerKilometer, 15, accuracy: 1e-8)
        XCTAssertEqual(value.kilometers, 14.4, accuracy: 1e-8)
        XCTAssertEqual(ride.estimate(charge: 5)?.kilometers, 0)
    }

    func testOnlyIntegratesPowerBracketingDistinctOdometerEndpoints() throws {
        var ride = Ride()
        ride.record(0...100, watts: nil)
        XCTAssertNil(ride.estimate())
        ride.record(101...155)
        XCTAssertNil(ride.estimate())
        ride.record(156...201)
        XCTAssertEqual(try XCTUnwrap(ride.estimate()).wattHoursPerKilometer, 15, accuracy: 1e-8)

        let trusted = ride.estimate()
        ride.estimator.recordPower(watts: 4_000, isCharging: false, at: 199)
        ride.estimator.recordDistance(odometerKm: 30, moving: true, at: 199)
        XCTAssertEqual(ride.estimate(), trusted)
        ride.record(203...245, watts: nil)
        XCTAssertEqual(ride.estimate(), trusted)
        ride.record(246...266, watts: nil)
        XCTAssertNil(ride.estimate())
    }

    func testPowerInterpolationAcrossOffsetAndQuantizedOdometerSamples() throws {
        var estimator = RideRangeEstimator()
        for seconds in 0...200 {
            let time = Double(seconds)
            // Alternating 200 and 400 W integrates to 300 W between every 2 s
            // odometer reading, even when those readings straddle power windows.
            if seconds.isMultiple(of: 2) {
                estimator.recordDistance(odometerKm: 30 + Double(seconds) * 0.005, moving: nil, at: time + 0.25)
            }
            let watts = seconds.isMultiple(of: 2) ? 200.0 : 400
            estimator.recordPower(watts: watts, isCharging: false, at: time + 0.5)
        }
        let value = try XCTUnwrap(estimate(estimator))
        XCTAssertEqual(value.wattHoursPerKilometer, 300 / 18, accuracy: 1e-8)
    }

    func testOdometerFirmwareStepsDoNotRestartWarmup() throws {
        for motion in [true, nil] as [Bool?] {
            var estimator = RideRangeEstimator()
            var nextPoll = 0.13
            for tick in 0...480 {
                let time = Double(tick) * 0.25
                if time >= nextPoll {
                    // At 20 km/h this firmware accumulates 27 m per five-sample batch,
                    // and publishes the cumulative odometer when another 100 m is crossed.
                    let batches = Int(nextPoll / 5.05)
                    let odometerKm = 1_234.0 + Double(batches * 27 / 100) * 0.1
                    estimator.recordDistance(odometerKm: odometerKm, moving: motion, at: nextPoll)
                    nextPoll += 1.5
                }
                estimator.recordPower(watts: 325, isCharging: false, at: time)
                if tick == 240 { XCTAssertNil(estimate(estimator)) }
                if tick == 420 { XCTAssertNotNil(estimate(estimator)) }
            }

            let value = try XCTUnwrap(estimate(estimator))
            XCTAssertEqual(value.wattHoursPerKilometer, 325 / 20, accuracy: 2.5)
            XCTAssertGreaterThan(value.kilometers, 10)
        }
    }

    func testMoreRecentHighConsumptionReducesRange() throws {
        var ride = Ride()
        ride.record(0...1_000)
        let baseline = try XCTUnwrap(ride.estimate())
        ride.record(1_001...1_200, watts: 600)
        let adapted = try XCTUnwrap(ride.estimate())
        XCTAssertGreaterThan(adapted.wattHoursPerKilometer, 24)
        XCTAssertLessThan(adapted.wattHoursPerKilometer, 30)
        XCTAssertLessThan(adapted.kilometers, baseline.kilometers)
    }

    func testRegenerationGetsLimitedCredit() throws {
        var ride = Ride()
        ride.record(0...150, watts: 800)
        ride.record(151...210, watts: -4_000)

        var withoutRegeneration = Ride()
        withoutRegeneration.record(0...150, watts: 800)
        withoutRegeneration.record(151...210, watts: 0)
        let recovered = try XCTUnwrap(ride.estimate()).wattHoursPerKilometer
        let uncredited = try XCTUnwrap(withoutRegeneration.estimate()).wattHoursPerKilometer
        XCTAssertLessThan(recovered, uncredited)
        XCTAssertGreaterThan(recovered, uncredited * 0.74)
    }

    func testPackHealthAndColdDerateCapacityAndChargingClearsHistory() throws {
        var ride = Ride()
        ride.record(0...150)
        let baseline = try XCTUnwrap(ride.estimate())
        let cold = try XCTUnwrap(ride.estimator.estimate(stateOfCharge: 50, capacityWh: 480,
                                                         batteryHealthPercent: 80, batteryTemperatureC: 0))
        XCTAssertEqual(cold.kilometers, baseline.kilometers * 0.8 * 0.85, accuracy: 1e-8)
        XCTAssertNil(ride.estimate(charge: .nan))
        XCTAssertNil(ride.estimator.estimate(stateOfCharge: 50, capacityWh: -.infinity,
                                              batteryHealthPercent: nil, batteryTemperatureC: nil))
        ride.estimator.recordPower(watts: -100, isCharging: true, at: 151)
        XCTAssertNil(ride.estimate())
    }

    func testObservedStopKeepsTheEstimateUntilTheNextDeparture() throws {
        var ride = Ride()
        ride.record(0...100)
        ride.record(101...161, distancePerSecond: 0, watts: 20, moving: false)
        let stopped = try XCTUnwrap(ride.estimate())
        ride.record(162...210, distancePerSecond: 0, watts: 20, moving: false)
        XCTAssertEqual(ride.estimate(), stopped)

        ride.estimator.recordDistance(odometerKm: ride.odometer, moving: true, at: 211)
        XCTAssertNil(ride.estimate())
        ride.record(212...310, watts: 400)
        XCTAssertEqual(try XCTUnwrap(ride.estimate()).wattHoursPerKilometer, 20, accuracy: 1e-8)
    }

    func testSuspensionAndSlowProgressDoNotQualifyAsObservedStandstill() throws {
        var ride = Ride()
        ride.record(0...100)
        ride.record(101...115, distancePerSecond: 0, watts: 20, moving: nil)
        ride.record(162...174, distancePerSecond: 0, watts: 20, moving: nil)
        ride.record(175...178, distancePerSecond: 0.0003, watts: 20, moving: nil)
        XCTAssertNotNil(ride.estimate())

        ride.record(179...235, distancePerSecond: 0, watts: 20, moving: nil)
        ride.record(236...245)
        XCTAssertNotNil(ride.estimate())
    }

    func testBacksteppingOrJumpingOdometerRestartsWarmup() throws {
        var ride = Ride()
        ride.record(0...100)
        XCTAssertNotNil(ride.estimate())
        ride.odometer = 20
        ride.record(101...200)
        XCTAssertNotNil(ride.estimate())
        ride.odometer = 25
        ride.record(201...202)
        XCTAssertNil(ride.estimate())
    }

    private struct Ride {
        var estimator = RideRangeEstimator()
        var odometer = 30.0

        mutating func record(
            _ times: ClosedRange<Int>, distancePerSecond: Double = 20.0 / 3_600, watts: Double? = 300,
            moving: Bool? = true
        ) {
            for time in times {
                odometer += distancePerSecond
                estimator.recordDistance(odometerKm: odometer, moving: moving, at: Double(time) + 0.25)
                estimator.recordPower(watts: watts, isCharging: false, at: Double(time) + 0.5)
            }
        }

        func estimate(charge: Double = 50) -> RideRangeEstimator.Estimate? {
            RideRangeEstimatorTests.estimate(estimator, charge: charge)
        }
    }

    private static func estimate(_ estimator: RideRangeEstimator, charge: Double = 50) -> RideRangeEstimator.Estimate? {
        estimator.estimate(stateOfCharge: charge, capacityWh: 480, batteryHealthPercent: nil, batteryTemperatureC: nil)
    }

    private func estimate(_ estimator: RideRangeEstimator) -> RideRangeEstimator.Estimate? {
        Self.estimate(estimator)
    }
}
