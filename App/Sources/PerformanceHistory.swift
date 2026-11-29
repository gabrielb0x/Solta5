import Combine
import Foundation
import Solta5Core

@MainActor
final class PerformanceHistory: ObservableObject {
    @Published private(set) var snapshot = PerformanceSnapshot()
    private var session = PerformanceSession()

    func begin(at now: TimeInterval) {
        session.begin(at: now)
        publish()
    }

    func record(batteryWatts: Double?, averageSpeedKph: Double?, temperatureRiseCelsius: Double?,
                at now: TimeInterval) {
        if session.record(batteryWatts: batteryWatts, averageSpeedKph: averageSpeedKph,
                          temperatureRiseCelsius: temperatureRiseCelsius, at: now) {
            publish()
        }
    }

    func finish(at now: TimeInterval) {
        session.finish(at: now)
        publish()
    }

    private func publish() {
        if snapshot != session.snapshot { snapshot = session.snapshot }
    }
}
