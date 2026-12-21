import ActivityKit
import Foundation

/// Owns the system Live Activity. All requests and updates for it are serialized.
@MainActor
final class LiveActivityController {
    private struct Desired: Equatable {
        let sessionID: UUID
        let state: ScooterActivityState
        let canStart: Bool
    }

    private var desired: Desired?
    private var activity: Activity<ScooterActivityAttributes>?
    private var attemptedSession: UUID?
    private var lastSent: ScooterActivityState?
    private var lastUpdate = 0.0
    private var cleanedPreviousActivities = false
    private var work: Task<Void, Never>?
    private let authorization = ActivityAuthorizationInfo()

    func refresh(sessionID: UUID?, state: ScooterActivityState?, canStart: Bool) {
        if let sessionID, let state, authorization.areActivitiesEnabled {
            desired = Desired(sessionID: sessionID, state: state, canStart: canStart)
        } else {
            desired = nil
            attemptedSession = nil
        }
        scheduleIfNeeded()
    }

    func end() {
        refresh(sessionID: nil, state: nil, canStart: false)
    }

    private func scheduleIfNeeded() {
        guard work == nil, needsReconciliation else { return }
        work = Task { [weak self] in
            guard let self else { return }
            await self.reconcile()
            self.work = nil
            self.scheduleIfNeeded()
        }
    }

    private var needsReconciliation: Bool {
        if !cleanedPreviousActivities { return true }
        guard let desired else { return activity != nil }
        if let activity {
            if activity.attributes.sessionID != desired.sessionID ||
                activity.activityState == .dismissed || activity.activityState == .ended { return true }
            let elapsed = ProcessInfo.processInfo.systemUptime - lastUpdate
            return elapsed >= 2 && (lastSent != desired.state || (desired.state.hasReadings && elapsed >= 8))
        }
        return desired.canStart && attemptedSession != desired.sessionID
    }

    private func reconcile() async {
        if !cleanedPreviousActivities {
            cleanedPreviousActivities = true
            // A previously terminated app may have left an old, disconnected activity.
            for old in Activity<ScooterActivityAttributes>.activities {
                await old.end(nil, dismissalPolicy: .immediate)
            }
        }

        if let current = activity {
            if current.activityState == .dismissed || current.activityState == .ended {
                activity = nil
                lastSent = nil
            } else if current.attributes.sessionID != desired?.sessionID {
                activity = nil
                lastSent = nil
                await current.end(nil, dismissalPolicy: .immediate)
            }
        }

        guard let desired else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let content = ActivityContent(state: desired.state, staleDate: Date().addingTimeInterval(12))
        if let activity {
            guard now - lastUpdate >= 2,
                  lastSent != desired.state || (desired.state.hasReadings && now - lastUpdate >= 8) else { return }
            lastSent = desired.state
            lastUpdate = now
            await activity.update(content)
        } else if desired.canStart && attemptedSession != desired.sessionID {
            // A user-dismissed activity stays dismissed throughout the current enabled session.
            attemptedSession = desired.sessionID
            do {
                activity = try Activity.request(attributes: ScooterActivityAttributes(sessionID: desired.sessionID),
                                               content: content, pushType: nil)
                lastSent = desired.state
                lastUpdate = now
            } catch {
                // iOS may deny the local request. Try again on the next connection or explicit enable.
            }
        }
    }
}
