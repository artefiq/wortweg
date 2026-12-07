import Foundation

/// The road from A1 to C1 (docs/decisions/0035-weekly-recap-and-map.md), with the targets from
/// the learning plan's roadmap.
public enum Level: String, CaseIterable, Sendable, Codable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1"

    /// Words to know by the end of the level. C1 has no number in the plan.
    public var targetWords: Int? {
        switch self {
        case .a1: 700
        case .a2: 1_500
        case .b1: 3_000
        case .b2: 4_000
        case .c1: nil
        }
    }

    /// Months in the plan, e.g. "Bulan 1–2".
    public var months: String {
        switch self {
        case .a1: String(localized: "Bulan 1–2", bundle: .module)
        case .a2: String(localized: "Bulan 3–4", bundle: .module)
        case .b1: String(localized: "Bulan 5–8", bundle: .module)
        case .b2: String(localized: "Bulan 9–13", bundle: .module)
        case .c1: String(localized: "Bulan 14–20", bundle: .module)
        }
    }

    /// What the level is for, in Indonesian.
    public var goal: String {
        switch self {
        case .a1: String(localized: "Memperkenalkan diri, belanja, tanya jalan, naik kendaraan umum", bundle: .module)
        case .a2: String(localized: "Percakapan sederhana tentang pengalaman dan rencana", bundle: .module)
        case .b1: String(localized: "Berpendapat, menulis email formal, ikut rapat sederhana", bundle: .module)
        case .b2: String(localized: "Rapat dan diskusi teknis, berita dan podcast, teks argumentatif", bundle: .module)
        case .c1:
            String(localized: "Bahasa Jerman luwes di kerja dan publik, teks panjang, makna tersirat", bundle: .module)
        }
    }

    /// The level the learner is working on: the first whose word target is not reached yet.
    public static func current(knownWords: Int) -> Level {
        allCases.first { ($0.targetWords ?? .max) > knownWords } ?? .c1
    }

    /// Progress through this level's words, 0…1, counting from the previous level's target.
    public func fraction(knownWords: Int) -> Double {
        guard let target = targetWords else { return 0 }
        let start = Level.allCases.firstIndex(of: self).flatMap { $0 > 0 ? Level.allCases[$0 - 1].targetWords : 0 } ?? 0
        return min(max(Double(knownWords - start) / Double(target - start), 0), 1)
    }
}

/// Last week in numbers, shown once at the start of a new week.
public struct WeeklyRecap: Sendable, Equatable {
    public struct Review: Sendable {
        public let at: Date
        public let remembered: Bool
        public init(at: Date, remembered: Bool) {
            self.at = at
            self.remembered = remembered
        }
    }

    public let start: Date
    public let end: Date
    /// Days with any study time.
    public let daysStudied: Int
    public let minutes: [Strand: Int]
    public let reviews: Int
    /// Share of reviews not answered Again, 0…1. Nil without reviews.
    public let retention: Double?
    public let newWords: Int
    /// Average dictation score, 0…1. Nil without dictations.
    public let dictation: Double?

    public var totalMinutes: Int { minutes.values.reduce(0, +) }
    /// The plan's 90 minutes a day, for the whole week.
    public static let targetMinutes = Strand.allCases.map(\.targetMinutes).reduce(0, +) * 7

    /// The week (Monday to Monday) before the one containing `now`.
    public static func lastWeek(before now: Date, calendar: Calendar = .iso) -> (start: Date, end: Date) {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let start = calendar.date(byAdding: .day, value: -7, to: thisWeek) ?? thisWeek
        return (start, thisWeek)
    }

    public init(
        now: Date, days: [String: StrandTime], reviews: [Review], firstSeen: [Date], dictations: [(Date, Double)],
        calendar: Calendar = .iso
    ) {
        let (start, end) = Self.lastWeek(before: now, calendar: calendar)
        self.start = start
        self.end = end
        let inWeek = { (date: Date) in date >= start && date < end }
        let dayKeys = Set(
            (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.map {
                let parts = calendar.dateComponents([.year, .month, .day], from: $0)
                return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
            })
        let weekDays = days.filter { dayKeys.contains($0.key) }.map(\.value)
        daysStudied = weekDays.filter { day in Strand.allCases.contains { day.seconds($0) > 0 } }.count
        minutes = Dictionary(
            uniqueKeysWithValues: Strand.allCases.map { strand in
                (strand, Int((weekDays.map { $0.seconds(strand) }.reduce(0, +) / 60).rounded()))
            })
        let weekReviews = reviews.filter { inWeek($0.at) }
        self.reviews = weekReviews.count
        retention =
            weekReviews.isEmpty
            ? nil : Double(weekReviews.filter(\.remembered).count) / Double(weekReviews.count)
        newWords = firstSeen.filter(inWeek).count
        let scores = dictations.filter { inWeek($0.0) }.map(\.1)
        dictation = scores.isEmpty ? nil : scores.reduce(0, +) / Double(scores.count)
    }

    /// Worth showing: something happened last week.
    public var hasActivity: Bool { daysStudied > 0 || reviews > 0 }

    /// Shown once per week: when the week has changed since it was last shown.
    public static func isDue(lastShown: Date?, now: Date, calendar: Calendar = .iso) -> Bool {
        guard let lastShown else { return true }
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        return lastShown < thisWeek
    }
}

extension Calendar {
    /// Weeks start on Monday, as in Germany and Indonesia, in the device's time zone.
    public static var iso: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = .current
        return calendar
    }
}
