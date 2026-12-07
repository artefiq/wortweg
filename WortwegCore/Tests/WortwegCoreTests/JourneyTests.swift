import Foundation
import Testing

@testable import WortwegCore

@Suite("Levels and weekly recap")
struct JourneyTests {
    var calendar: Calendar = {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta") ?? .gmt
        return calendar
    }()

    func at(_ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)) ?? .now
    }

    @Test("the current level is the first whose word target is not reached")
    func current() {
        #expect(Level.current(knownWords: 0) == .a1)
        #expect(Level.current(knownWords: 700) == .a2)
        #expect(Level.current(knownWords: 3_999) == .b2)
        #expect(Level.current(knownWords: 9_000) == .c1)
    }

    @Test("progress within a level counts from the previous target")
    func fraction() {
        #expect(Level.a1.fraction(knownWords: 350) == 0.5)
        #expect(Level.a2.fraction(knownWords: 1_100) == 0.5)
        #expect(Level.a2.fraction(knownWords: 100) == 0)
        #expect(Level.c1.fraction(knownWords: 9_000) == 0)
    }

    @Test("the recap covers Monday to Sunday of last week")
    func recap() {
        // 2026-12-07 is a Monday; "now" is Wednesday the 9th, so last week is Nov 30 – Dec 6.
        let days = [
            "2026-11-30": StrandTime([.form: 600, .input: 1_200]),
            "2026-12-02": StrandTime([.form: 300]),
            "2026-12-07": StrandTime([.form: 6_000]),
        ]
        let reviews = [
            WeeklyRecap.Review(at: at(1), remembered: true), WeeklyRecap.Review(at: at(2), remembered: false),
            WeeklyRecap.Review(at: at(3), remembered: true), WeeklyRecap.Review(at: at(3), remembered: true),
            WeeklyRecap.Review(at: at(8), remembered: false),
        ]
        let recap = WeeklyRecap(
            now: at(9), days: days, reviews: reviews, firstSeen: [at(1), at(5), at(8)],
            dictations: [(at(2), 0.8), (at(4), 1.0), (at(8), 0.1)], calendar: calendar)
        #expect(recap.daysStudied == 2)
        #expect(recap.minutes[.form] == 15)
        #expect(recap.minutes[.input] == 20)
        #expect(recap.totalMinutes == 35)
        #expect(recap.reviews == 4)
        #expect(recap.retention == 0.75)
        #expect(recap.newWords == 2)
        #expect(recap.dictation == 0.9)
        #expect(recap.hasActivity)
        #expect(WeeklyRecap.targetMinutes == 630)
    }

    @Test("an empty week has nothing to show")
    func empty() {
        let recap = WeeklyRecap(now: at(9), days: [:], reviews: [], firstSeen: [], dictations: [], calendar: calendar)
        #expect(!recap.hasActivity)
        #expect(recap.retention == nil)
    }

    @Test("shown once a week")
    func due() {
        #expect(WeeklyRecap.isDue(lastShown: nil, now: at(9), calendar: calendar))
        #expect(!WeeklyRecap.isDue(lastShown: at(7, 8), now: at(9), calendar: calendar))
        #expect(WeeklyRecap.isDue(lastShown: at(6), now: at(9), calendar: calendar))
    }
}
