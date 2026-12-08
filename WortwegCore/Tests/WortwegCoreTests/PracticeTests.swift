import Foundation
import Testing

@testable import WortwegCore

/// Always returns the same value, so "random" choices are predictable in tests.
struct FixedRandom: RandomNumberGenerator {
    var value: UInt64 = 0
    mutating func next() -> UInt64 { value }
}

@Suite("Minimal pairs")
struct MinimalPairTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let pairs = [
        MinimalPair("o / ö", ("schon", "sudah"), ("schön", "indah")),
        MinimalPair("o / ö", ("Tochter", "anak perempuan"), ("Töchter", "anak-anak perempuan")),
        MinimalPair("z / s", ("Zeit", "waktu"), ("seit", "sejak")),
    ]

    @Test("ids are the two words, folded")
    func ids() {
        #expect(pairs[0].id == "schon-schoen")
    }

    @Test("the bundled list has two words and two meanings per pair and no repeated ids")
    func bundled() {
        #expect(MinimalPairs.all.allSatisfy { $0.words.count == 2 && $0.glosses.count == 2 })
        #expect(Set(MinimalPairs.all.map(\.id)).count == MinimalPairs.all.count)
    }

    @Test("starts with the first contrast, then contrasts take turns")
    func rotation() {
        var random = FixedRandom()
        let first = MinimalPairs.next(from: pairs, history: [], using: &random)
        #expect(first?.pair.id == "schon-schoen")
        let history = [MinimalPairs.Attempt(pairID: "schon-schoen", correct: true, at: now)]
        #expect(MinimalPairs.next(from: pairs, history: history, using: &random)?.pair.contrast == "z / s")
    }

    @Test("within a contrast the pair heard longest ago goes next")
    func withinContrast() {
        var random = FixedRandom()
        let history = [
            MinimalPairs.Attempt(pairID: "schon-schoen", correct: true, at: now),
            MinimalPairs.Attempt(pairID: "zeit-seit", correct: true, at: now.addingTimeInterval(60)),
        ]
        #expect(MinimalPairs.next(from: pairs, history: history, using: &random)?.pair.id == "tochter-toechter")
    }

    @Test("a contrast with 9 of the last 10 right is mastered and drops out")
    func mastered() {
        var random = FixedRandom()
        var history = (0..<10).map {
            MinimalPairs.Attempt(pairID: "zeit-seit", correct: $0 != 3, at: now.addingTimeInterval(Double($0)))
        }
        history.insert(
            MinimalPairs.Attempt(pairID: "schon-schoen", correct: true, at: now.addingTimeInterval(100)), at: 0)
        #expect(MinimalPairs.mastered(in: pairs, history: history) == ["z / s"])
        #expect(MinimalPairs.next(from: pairs, history: history, using: &random)?.pair.contrast == "o / ö")
    }

    @Test("8 of 10 is not mastered yet")
    func notMastered() {
        let history = (0..<10).map {
            MinimalPairs.Attempt(pairID: "zeit-seit", correct: $0 > 1, at: now.addingTimeInterval(Double($0)))
        }
        #expect(MinimalPairs.mastered(in: pairs, history: history).isEmpty)
    }

    @Test("once everything is mastered, all contrasts come back into the rotation")
    func allMastered() {
        var random = FixedRandom()
        let history = pairs.flatMap { pair in
            (0..<10).map {
                MinimalPairs.Attempt(pairID: pair.id, correct: true, at: now.addingTimeInterval(Double($0)))
            }
        }
        #expect(MinimalPairs.next(from: pairs, history: history, using: &random) != nil)
    }

    @Test("the question knows which tap is right")
    func question() {
        let question = PairQuestion(pair: pairs[0], target: 1)
        #expect(question.played == "schön")
        #expect(question.isCorrect(1))
        #expect(!question.isCorrect(0))
    }

    @Test("a missed item can stay missed instead of coming back")
    func noRequeue() {
        var sprint = Sprint(cards: [StudyCard.pairSlot(id: "pair-1")])
        sprint.answer(knewIt: false, requeues: false)
        #expect(sprint.isFinished)
        #expect(sprint.cards.count == 1)
    }
}

@Suite("Output and fluency picks")
struct PracticePickTests {
    let deck = SampleDeck.a1
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func state(_ id: String, _ phase: ReviewPhase, stability: Double = 3) -> ReviewState {
        ReviewState(
            cardID: id, phase: phase, memory: MemoryState(stability: stability, difficulty: 5), due: now,
            lastReview: now, firstSeen: now, reps: 2, lapses: 0)
    }

    @Test("output uses cards already met, never-practised first, then oldest")
    func output() {
        let states = [
            deck[0].id: state(deck[0].id, .learning),
            deck[1].id: state(deck[1].id, .review),
            deck[2].id: state(deck[2].id, .review),
        ]
        let picked = OutputPractice.pick(
            deck: deck, states: states,
            lastPracticed: [deck[0].id: now, deck[1].id: now.addingTimeInterval(-60)])
        #expect(picked.map(\.id) == [deck[2].id, deck[1].id, deck[0].id])
    }

    @Test("output leaves out words being relearned until they are remembered again")
    func outputSkipsForgotten() {
        let states = [
            deck[0].id: state(deck[0].id, .relearning),
            deck[1].id: state(deck[1].id, .review),
        ]
        let picked = OutputPractice.pick(deck: deck, states: states, lastPracticed: [:])
        #expect(picked.map(\.id) == [deck[1].id])
    }

    @Test("a fluency Lagi on a known word counts as forgotten; Bisa and other phases change nothing")
    func fluencyRating() {
        #expect(FluencyPractice.rating(knewIt: false, phase: .review) == .again)
        #expect(FluencyPractice.rating(knewIt: true, phase: .review) == nil)
        #expect(FluencyPractice.rating(knewIt: false, phase: .relearning) == nil)
        #expect(FluencyPractice.rating(knewIt: false, phase: nil) == nil)
    }

    @Test("output skips unseen cards and is empty for a fresh learner")
    func outputEmpty() {
        #expect(OutputPractice.pick(deck: deck, states: [:], lastPracticed: [:]).isEmpty)
    }

    @Test("fluency waits for five known words, then serves the most stable first")
    func fluency() {
        var states = Dictionary(
            uniqueKeysWithValues: deck.prefix(4).map { ($0.id, state($0.id, .review)) })
        #expect(FluencyPractice.pick(deck: deck, states: states).isEmpty)
        states[deck[4].id] = state(deck[4].id, .review, stability: 30)
        states[deck[5].id] = state(deck[5].id, .learning)
        let picked = FluencyPractice.pick(deck: deck, states: states)
        #expect(picked.count == 5)
        #expect(picked.first?.id == deck[4].id)
        #expect(!picked.contains { $0.id == deck[5].id })
    }

    @Test("pace is cards per minute")
    func pace() {
        #expect(FluencyPractice.pace(cards: 20, seconds: 60) == 20)
        #expect(FluencyPractice.pace(cards: 10, seconds: 45) == 13.3)
        #expect(FluencyPractice.pace(cards: 10, seconds: 0) == 0)
    }
}

@Suite("Reminders and widget snapshot")
struct ReminderTests {
    var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta") ?? .gmt
        return calendar
    }()

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? .now
    }

    @Test("the usual hour is the median of recent answers, 19 without any")
    func usualHour() {
        #expect(Reminder.usualHour(answers: [], now: at(8, 12), calendar: calendar) == 19)
        let answers = [at(5, 7), at(6, 7, 30), at(7, 21), at(1, 22)]
        #expect(Reminder.usualHour(answers: answers, now: at(8, 12), calendar: calendar) == 7)
    }

    @Test("answers older than two weeks do not count")
    func lookback() {
        let answers = [calendar.date(byAdding: .day, value: -20, to: at(8, 6)) ?? .now]
        #expect(Reminder.usualHour(answers: answers, now: at(8, 12), calendar: calendar) == 19)
    }

    @Test("today is skipped once studied or once the hour has passed; three days ahead at most")
    func fireDates() {
        let open = Reminder.fireDates(now: at(8, 12), hour: 19, studiedToday: false, calendar: calendar)
        #expect(open == [at(8, 19), at(9, 19), at(10, 19)])
        let studied = Reminder.fireDates(now: at(8, 12), hour: 19, studiedToday: true, calendar: calendar)
        #expect(studied == [at(9, 19), at(10, 19), at(11, 19)])
        let late = Reminder.fireDates(now: at(8, 20), hour: 19, studiedToday: false, calendar: calendar)
        #expect(late.first == at(9, 19))
    }

    @Test("no message when nothing waits")
    func message() {
        #expect(Reminder.message(waiting: 0) == nil)
        #expect(Reminder.message(waiting: 12)?.hasPrefix("12 ") == true, "the count leads, in either language")
    }

    @Test("the widget counts cards coming due and a new day's new cards")
    func snapshot() {
        let saved = at(8, 12)
        let snapshot = DueSnapshot(
            savedAt: saved, dueNow: 3, freshToday: 2, newPerDay: 15, upcoming: [at(8, 18), at(8, 13)],
            formMinutes: 10, formTarget: 25)
        #expect(snapshot.waiting(at: saved, calendar: calendar) == 5)
        #expect(snapshot.waiting(at: at(8, 14), calendar: calendar) == 6)
        #expect(snapshot.waiting(at: at(9, 8), calendar: calendar) == 3 + 2 + 15)
        #expect(snapshot.formMinutes(at: at(9, 8), calendar: calendar) == 0)
        #expect(snapshot.timeline(from: saved, calendar: calendar) == [saved, at(8, 13), at(8, 18), at(9, 0)])
    }

    @Test("the snapshot survives a round trip through JSON")
    func codable() throws {
        let snapshot = DueSnapshot(
            savedAt: at(8, 12), dueNow: 1, freshToday: 0, newPerDay: 5, upcoming: [], formMinutes: 0, formTarget: 25)
        let data = try JSONEncoder().encode(snapshot)
        #expect(try JSONDecoder().decode(DueSnapshot.self, from: data) == snapshot)
    }
}
