import Foundation
import SwiftData
import UserNotifications
import WidgetKit
import WortwegCore

/// The widget snapshot and the daily reminders (docs/decisions/0031-reminders-and-widget.md),
/// and the small settings that steer them.
extension ProgressStore {
    private enum NudgeKeys {
        static let reminders = "reminders.on"
        static let asked = "reminders.asked"
        static let speed = "speech.speed"
    }

    /// Daily reminders, off until the learner says yes to the system prompt.
    var remindersOn: Bool {
        get {
            _ = settingsRevision
            return settings.bool(forKey: NudgeKeys.reminders)
        }
        set {
            settings.set(newValue, forKey: NudgeKeys.reminders)
            settingsRevision += 1
        }
    }

    /// Voice speed for words and sentences outside dictation (0032): 0.75, 1 or 1.15.
    var speechSpeed: Double {
        get {
            _ = settingsRevision
            let stored = settings.double(forKey: NudgeKeys.speed)
            return stored > 0 ? stored : 1
        }
        set {
            settings.set(newValue, forKey: NudgeKeys.speed)
            settingsRevision += 1
            Speaker.shared.baseSpeed = newValue
        }
    }

    /// Asks for notification permission once, after the first finished sprint: by then the
    /// learner knows what the reminder would be for.
    func offerRemindersOnce() async {
        // UI tests must never meet the system alert.
        guard !settings.bool(forKey: NudgeKeys.asked), !ProcessInfo.processInfo.arguments.contains("-uiTesting"),
            !isDemo
        else { return }
        settings.set(true, forKey: NudgeKeys.asked)
        await turnRemindersOn()
    }

    /// Asks the system if needed. Returns whether reminders are on afterwards.
    @discardableResult
    func turnRemindersOn() async -> Bool {
        let granted =
            (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]))
            ?? false
        remindersOn = granted
        await refreshNudges()
        return granted
    }

    /// Rewrites the widget snapshot and replans the reminders. Called when the app goes to
    /// the background and after a sprint.
    func refreshNudges(at now: Date = .now) async {
        // Demo data must not replace the real widget count or reminders (0060).
        guard !isDemo else { return }
        saveWidgetSnapshot(at: now)
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard remindersOn else { return }
        let hour = Reminder.usualHour(answers: answerTimes(at: now), now: now)
        let studiedToday = strandTime(at: now).minutes(.form) > 0
        for (index, fire) in Reminder.fireDates(now: now, hour: hour, studiedToday: studiedToday).enumerated() {
            guard let body = Reminder.message(waiting: queue(at: fire).waitingCount) else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Wortweg"
            content.body = body
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(
                UNNotificationRequest(identifier: "reminder-\(index)", content: content, trigger: trigger))
        }
    }

    /// When answers were given in the last two weeks, for the usual study hour.
    private func answerTimes(at now: Date) -> [Date] {
        let since = now.addingTimeInterval(-Double(Reminder.lookbackDays) * 86_400)
        let logs =
            (try? context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.reviewedAt >= since }))) ?? []
        return logs.map(\.reviewedAt)
    }

    /// What the widget needs to count on its own until the app runs again.
    func dueSnapshot(at now: Date = .now) -> DueSnapshot {
        let queue = queue(at: now)
        let horizon = now.addingTimeInterval(2 * 86_400)
        let upcoming = states.values.filter { $0.phase != .new && $0.due > now && $0.due <= horizon }.map(\.due)
        return DueSnapshot(
            savedAt: now, dueNow: queue.due.count, freshToday: queue.fresh.count, newPerDay: RunQueue.learningLimit,
            upcoming: upcoming, formMinutes: strandTime(at: now).minutes(.form),
            formTarget: Strand.form.targetMinutes)
    }

    private func saveWidgetSnapshot(at now: Date) {
        guard let shared = UserDefaults(suiteName: DueSnapshot.appGroup),
            let data = try? JSONEncoder().encode(dueSnapshot(at: now))
        else { return }
        shared.set(data, forKey: DueSnapshot.key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
