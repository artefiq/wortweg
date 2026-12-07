import Foundation
import Testing

@testable import WortwegCore

@Suite("FSRS-5 memory model")
struct FSRSTests {
    let fsrs = FSRS()

    @Test("first rating sets stability from the default weights")
    func initialStability() {
        #expect(fsrs.initialState(.again).stability == 0.40255)
        #expect(fsrs.initialState(.good).stability == 3.173)
        #expect(fsrs.initialState(.easy).stability == 15.69105)
    }

    @Test("first rating sets difficulty: D0(G) = w4 - e^(w5(G-1)) + 1")
    func initialDifficulty() {
        #expect(abs(fsrs.initialState(.again).difficulty - 7.1949) < 0.0001)
        #expect(abs(fsrs.initialState(.good).difficulty - 5.2824) < 0.001)
        #expect(abs(fsrs.initialState(.easy).difficulty - 3.2244) < 0.001)
    }

    @Test("recall probability is 90% after exactly one stability")
    func retrievabilityAtStability() {
        #expect(abs(fsrs.retrievability(elapsedDays: 10, stability: 10) - 0.9) < 1e-9)
        #expect(fsrs.retrievability(elapsedDays: 0, stability: 10) == 1)
        #expect(fsrs.retrievability(elapsedDays: 30, stability: 10) < 0.9)
    }

    @Test("at 90% desired retention the interval equals the stability")
    func intervalEqualsStability() {
        #expect(abs(fsrs.intervalDays(stability: 7.5) - 7.5) < 1e-9)
        let stricter = FSRS(desiredRetention: 0.95)
        #expect(stricter.intervalDays(stability: 7.5) < 7.5)
    }

    @Test("a good review on time grows stability (worked example)")
    func goodOnTime() {
        let start = fsrs.initialState(.good)
        let next = fsrs.nextState(start, elapsedDays: start.stability, rating: .good)
        #expect(abs(next.stability - 11.13) < 0.05)
        #expect(abs(next.difficulty - 5.2729) < 0.001)
    }

    @Test("ratings order stability: again < hard < good < easy")
    func ratingOrder() {
        let start = MemoryState(stability: 10, difficulty: 5)
        let s = Rating.allCases.map { fsrs.nextState(start, elapsedDays: 10, rating: $0).stability }
        #expect(s[0] < start.stability)
        #expect(s[0] < s[1] && s[1] < s[2] && s[2] < s[3])
    }

    @Test("forgetting never increases stability")
    func lapseCaps() {
        let start = MemoryState(stability: 0.5, difficulty: 2)
        #expect(fsrs.nextState(start, elapsedDays: 30, rating: .again).stability <= 0.5)
    }

    @Test("difficulty stays within 1...10")
    func difficultyBounds() {
        var hard = MemoryState(stability: 5, difficulty: 9.9)
        var easy = MemoryState(stability: 5, difficulty: 1.1)
        for _ in 0..<50 {
            hard = fsrs.nextState(hard, elapsedDays: 5, rating: .again)
            easy = fsrs.nextState(easy, elapsedDays: 5, rating: .easy)
        }
        #expect(hard.difficulty <= 10 && hard.difficulty > 9)
        #expect(easy.difficulty >= 1 && easy.difficulty < 2)
    }

    @Test("same-day review uses the short-term formula")
    func sameDay() {
        let start = MemoryState(stability: 3, difficulty: 5)
        let next = fsrs.nextState(start, elapsedDays: 0.01, rating: .good)
        // S * e^(w17 * (0 + w18)) = 3 * e^(0.51655 * 0.6621)
        #expect(abs(next.stability - 3 * exp(0.51655 * 0.6621)) < 1e-9)
    }
}

@Suite("Scheduler")
struct SchedulerTests {
    let scheduler = Scheduler()
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("a new card answered right comes back in 10 minutes first")
    func newGoodIsLearning() {
        let next = scheduler.review(.new(cardID: "zug"), rating: .good, at: now)
        #expect(next.phase == .learning)
        #expect(next.due == now.addingTimeInterval(600))
        #expect(next.reps == 1)
        #expect(next.firstSeen == now)
    }

    @Test("a learning card answered right graduates to a whole-day interval")
    func graduates() {
        let learning = scheduler.review(.new(cardID: "zug"), rating: .good, at: now)
        let later = now.addingTimeInterval(600)
        let next = scheduler.review(learning, rating: .good, at: later)
        #expect(next.phase == .review)
        let days = next.due.timeIntervalSince(later) / 86_400
        #expect(days >= 1 && days == days.rounded())
    }

    @Test("easy on a new card skips learning")
    func easySkips() {
        let next = scheduler.review(.new(cardID: "zug"), rating: .easy, at: now)
        #expect(next.phase == .review)
        #expect(next.due.timeIntervalSince(now) / 86_400 == 16)
    }

    @Test("forgetting a review card is a lapse and relearns in 10 minutes")
    func lapse() {
        var card = scheduler.review(.new(cardID: "zug"), rating: .easy, at: now)
        let later = card.due
        card = scheduler.review(card, rating: .again, at: later)
        #expect(card.phase == .relearning)
        #expect(card.lapses == 1)
        #expect(card.due == later.addingTimeInterval(600))
    }

    @Test("again on a new card stays in learning")
    func newAgain() {
        let next = scheduler.review(.new(cardID: "zug"), rating: .again, at: now)
        #expect(next.phase == .learning)
        #expect(next.lapses == 0)
    }

    @Test("intervals cap at the maximum")
    func cap() {
        var card = ReviewState(
            cardID: "zug", phase: .review, memory: MemoryState(stability: 90_000, difficulty: 1),
            due: now, lastReview: now.addingTimeInterval(-86_400 * 90_000), firstSeen: now, reps: 9, lapses: 0)
        card = scheduler.review(card, rating: .easy, at: now)
        #expect(card.due.timeIntervalSince(now) / 86_400 == Double(scheduler.maximumIntervalDays))
    }
}
