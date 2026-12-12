import Foundation

/// When to nudge the learner (docs/decisions/0031-reminders-and-widget.md).
public enum Reminder {
    /// Used until there are answers to learn the habit from.
    public static let defaultHour = 19
    /// Answers older than this do not shape the habit any more.
    public static let lookbackDays = 14
    /// Reminders planned ahead. After this many days without opening the app it goes quiet.
    public static let daysAhead = 3

    /// The hour the learner usually studies: the median hour of their answers in the last two
    /// weeks, so the nudge comes when they already tend to have time.
    public static func usualHour(answers: [Date], now: Date, calendar: Calendar = .current) -> Int {
        let since = now.addingTimeInterval(-Double(lookbackDays) * 86_400)
        let hours = answers.filter { $0 >= since && $0 <= now }.map { calendar.component(.hour, from: $0) }.sorted()
        guard !hours.isEmpty else { return defaultHour }
        return hours[(hours.count - 1) / 2]
    }

    /// Up to `daysAhead` times at `hour`: today if that hour is still ahead and nothing was
    /// studied today, then the following days.
    public static func fireDates(now: Date, hour: Int, studiedToday: Bool, calendar: Calendar = .current) -> [Date] {
        let startOfDay = calendar.startOfDay(for: now)
        return (0..<(daysAhead + 1)).compactMap { offset -> Date? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: startOfDay),
                let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
            else { return nil }
            if offset == 0 && (studiedToday || fire <= now) { return nil }
            return fire
        }
        .prefix(daysAhead)
        .map { $0 }
    }

    /// The notification's text, or nil when nothing is waiting (no reminder for an empty queue).
    public static func message(waiting: Int) -> String? {
        guard waiting > 0 else { return nil }
        return waiting == 1
            ? String(localized: "1 kartu menunggu. Satu sprint, 3 menit.", bundle: .module)
            : String(localized: "\(waiting) kartu menunggu. Satu sprint, 3 menit.", bundle: .module)
    }
}

/// What the widget shows, written by the app whenever progress changes. The widget cannot
/// open the app's database, so the app leaves enough here to count forward on its own.
public struct DueSnapshot: Codable, Sendable, Equatable {
    public let savedAt: Date
    /// Reviews due when saved.
    public let dueNow: Int
    /// New cards still allowed today when saved.
    public let freshToday: Int
    /// New cards a later day can bring, for counting after midnight: the learning limit (0059).
    public let newPerDay: Int
    /// Due times of started cards that were not due yet when saved, sorted.
    public let upcoming: [Date]
    public let formMinutes: Int
    public let formTarget: Int

    public init(
        savedAt: Date, dueNow: Int, freshToday: Int, newPerDay: Int, upcoming: [Date], formMinutes: Int,
        formTarget: Int
    ) {
        self.savedAt = savedAt
        self.dueNow = dueNow
        self.freshToday = freshToday
        self.newPerDay = newPerDay
        self.upcoming = upcoming.sorted()
        self.formMinutes = formMinutes
        self.formTarget = formTarget
    }

    public static let key = "widget.snapshot"
    public static let appGroup = "group.com.artefiq.wortweg"

    /// Cards waiting at `date`: what was due, plus what has come due since, plus today's (or,
    /// after midnight, a new day's) new cards.
    public func waiting(at date: Date, calendar: Calendar = .current) -> Int {
        let fresh = calendar.isDate(date, inSameDayAs: savedAt) ? freshToday : newPerDay
        return dueNow + upcoming.filter { $0 <= date }.count + fresh
    }

    /// Minutes of form work shown on the widget; zero once the day has changed.
    public func formMinutes(at date: Date, calendar: Calendar = .current) -> Int {
        calendar.isDate(date, inSameDayAs: savedAt) ? formMinutes : 0
    }

    /// When the widget should redraw: now, each time a card comes due, and midnight.
    /// At most `limit` entries; WidgetKit asks again after the last one.
    public func timeline(from now: Date, limit: Int = 24, calendar: Calendar = .current) -> [Date] {
        let midnight = calendar.startOfDay(for: now).addingTimeInterval(86_400)
        let changes = Set(upcoming.filter { $0 > now } + [midnight]).sorted()
        return Array(([now] + changes).prefix(limit))
    }
}
