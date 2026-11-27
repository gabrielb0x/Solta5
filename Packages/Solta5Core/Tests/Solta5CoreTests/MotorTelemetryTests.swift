import XCTest
@testable import Solta5Core

final class MotorTelemetryTests: XCTestCase {
    func testPackPowerDirectionAndChargerExclusion() throws {
        var estimator = MotorTelemetryEstimator()

        let propulsion = estimator.update(voltage: 48, current: 10, speedKph: 25, at: 0)
        XCTAssertEqual(propulsion.electricalWatts, 480)
        XCTAssertEqual(propulsion.flow, .consumption)
        XCTAssertEqual(try XCTUnwrap(propulsion.estimatedHeatLossWatts), 22, accuracy: 0.001)
        XCTAssertNil(propulsion.estimatedTemperatureRiseCelsius)

        let recovery = estimator.update(voltage: 48, current: -10, speedKph: 25, at: 1)
        XCTAssertEqual(recovery.electricalWatts, -480)
        XCTAssertEqual(recovery.flow, .returningEnergy)
        XCTAssertEqual(recovery.estimatedHeatLossWatts, propulsion.estimatedHeatLossWatts)

        let charging = estimator.update(voltage: 48, current: -1.3, speedKph: nil, at: 2, isCharging: true)
        XCTAssertEqual(try XCTUnwrap(charging.electricalWatts), -62.4, accuracy: 0.001)
        XCTAssertEqual(charging.flow, .charging)
        XCTAssertEqual(charging.estimatedHeatLossWatts, 0)
    }

    func testAccumulationAndCoolingUseElapsedTime() throws {
        var estimator = MotorTelemetryEstimator()
        _ = estimator.update(voltage: 48, current: 20, speedKph: 25, at: 0)
        let warming = estimator.update(voltage: 48, current: 20, speedKph: 25, at: 4)
        let warmingRise = try XCTUnwrap(warming.estimatedTemperatureRiseCelsius)
        XCTAssertGreaterThan(warmingRise, 0)

        let stopped = estimator.update(voltage: 48, current: 0, speedKph: 0, at: 5)
        let stoppedRise = try XCTUnwrap(stopped.estimatedTemperatureRiseCelsius)
        XCTAssertEqual(stopped.flow, .idle)
        XCTAssertGreaterThan(stoppedRise, warmingRise)

        let cooling = estimator.update(voltage: 48, current: 0, speedKph: 0, at: 9)
        let coolingRise = try XCTUnwrap(cooling.estimatedTemperatureRiseCelsius)
        XCTAssertLessThan(coolingRise, stoppedRise)
        XCTAssertGreaterThan(coolingRise, 0)
    }

    func testInvalidAndOutOfOrderSamplesPreserveContinuity() throws {
        var estimator = MotorTelemetryEstimator()
        let first = estimator.update(voltage: 48, current: 10, speedKph: 0, at: 10)
        let invalid = estimator.update(voltage: -48, current: .nan, speedKph: .infinity, at: 11)
        XCTAssertNil(invalid.electricalWatts)
        XCTAssertNil(invalid.estimatedHeatLossWatts)
        XCTAssertNil(invalid.estimatedTemperatureRiseCelsius)

        let outOfOrder = estimator.update(voltage: 48, current: 20, speedKph: 0, at: 10.5)
        XCTAssertNil(outOfOrder.electricalWatts)
        let resumed = estimator.update(voltage: 48, current: 10, speedKph: nil, at: 12)
        XCTAssertEqual(resumed.estimatedHeatLossWatts, first.estimatedHeatLossWatts)
        XCTAssertGreaterThan(try XCTUnwrap(resumed.estimatedTemperatureRiseCelsius), 0)
    }

    func testLongGapStartsNewThermalBaseline() throws {
        var estimator = MotorTelemetryEstimator()
        _ = estimator.update(voltage: 48, current: 20, speedKph: 25, at: 0)
        let warming = estimator.update(voltage: 48, current: 20, speedKph: 25, at: 1)
        XCTAssertGreaterThan(try XCTUnwrap(warming.estimatedTemperatureRiseCelsius), 0)

        let afterGap = estimator.update(voltage: 48, current: 10, speedKph: nil, at: 9)
        XCTAssertEqual(afterGap.electricalWatts, 480)
        XCTAssertNil(afterGap.estimatedTemperatureRiseCelsius)

        let idleAfterGap = estimator.update(voltage: 48, current: 0, speedKph: 0, at: 10)
        let rise = try XCTUnwrap(idleAfterGap.estimatedTemperatureRiseCelsius)
        XCTAssertGreaterThan(rise, 0)
        XCTAssertLessThan(rise, try XCTUnwrap(warming.estimatedTemperatureRiseCelsius))
    }
}
