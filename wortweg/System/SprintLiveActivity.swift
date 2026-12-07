import ActivityKit
import Foundation
import OSLog
import WortwegCore

/// Starts, updates and ends the sprint's Live Activity, so progress shows on the Lock Screen and
/// in the Dynamic Island when the learner leaves mid-sprint (0038).
@MainActor
final class SprintLiveActivity {
    static let shared = SprintLiveActivity()
    private var activity: Activity<SprintActivityAttributes>?
    private static let log = Logger(subsystem: "com.artefiq.wortweg", category: "live-activity")

    func start(title: String, total: Int) {
        end()
        guard
            ActivityAuthorizationInfo().areActivitiesEnabled
                || {
                    Self.log.error("Live Activities off"); return false
                }(),
            !ProcessInfo.processInfo.arguments.contains("-uiTesting")
        else { return }
        let attributes = SprintActivityAttributes(title: title, startedAt: .now)
        let state = SprintActivityAttributes.ContentState(done: 0, total: total, combo: 0)
        do {
            activity = try Activity.request(
                attributes: attributes, content: ActivityContent(state: state, staleDate: nil))
        } catch {
            Self.log.error("Live Activity not started: \(error.localizedDescription, privacy: .public)")
        }
    }

    func update(done: Int, total: Int, combo: Int) {
        guard let id = activity?.id else { return }
        let state = SprintActivityAttributes.ContentState(done: done, total: total, combo: combo)
        // Activity is not Sendable, so the task finds it again by id.
        Task.detached { await Self.find(id)?.update(ActivityContent(state: state, staleDate: nil)) }
    }

    /// Ends right away: a finished or abandoned sprint has nothing left to show.
    func end() {
        guard let id = activity?.id else { return }
        activity = nil
        Task.detached { await Self.find(id)?.end(nil, dismissalPolicy: .immediate) }
    }

    private nonisolated static func find(_ id: String) -> Activity<SprintActivityAttributes>? {
        Activity<SprintActivityAttributes>.activities.first { $0.id == id }
    }
}
