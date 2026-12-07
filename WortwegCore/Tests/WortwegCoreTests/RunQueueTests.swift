import Foundation
import Testing

@testable import WortwegCore

@Suite("Run queue")
struct RunQueueTests {
    let deck = SampleDeck.a1
    let now = Date(timeIntervalSince1970: 1_800_000_000)  // 08:00 UTC
    let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    func state(_ id: String, _ phase: ReviewPhase, dueIn seconds: TimeInterval, firstSeen: Date? = nil) -> ReviewState {
        ReviewState(
            cardID: id, phase: phase, memory: MemoryState(stability: 3, difficulty: 5),
            due: now.addingTimeInterval(seconds), lastReview: now.addingTimeInterval(-86_400),
            firstSeen: firstSeen ?? now.addingTimeInterval(-86_400 * 5), reps: 1, lapses: 0)
    }

    @Test("due reviews come first, most overdue first, then new cards in deck order")
    func order() {
        let states = [
            "brot": state("brot", .review, dueIn: -60),
            "zug": state("zug", .review, dueIn: -3_600),
            "tuer": state("tuer", .review, dueIn: 86_400),
        ]
        let queue = RunQueue(deck: deck, states: states, now: now, newPerDay: 15, calendar: utc)
        let ids = queue.next(12).map(\.id)
        #expect(Array(ids.prefix(2)) == ["zug", "brot"])
        #expect(!ids.contains("tuer"))
        #expect(ids.dropFirst(2).first == "wohnung")
    }

    @Test("new cards respect what is left of today's limit")
    func newLimit() {
        let today = now.addingTimeInterval(-3_600)
        let states = [
            "zug": state("zug", .review, dueIn: 86_400, firstSeen: today),
            "wohnung": state("wohnung", .review, dueIn: 86_400, firstSeen: today),
        ]
        let queue = RunQueue(deck: deck, states: states, now: now, newPerDay: 3, calendar: utc)
        #expect(queue.newLeftToday == 1)
        #expect(queue.next(12).map(\.id) == ["brot"])
    }

    @Test("learning cards are pulled ahead only when nothing else is left")
    func learnAhead() {
        var states: [String: ReviewState] = [:]
        for card in deck { states[card.id] = state(card.id, .review, dueIn: 86_400) }
        states["zug"] = state("zug", .learning, dueIn: 300)
        let queue = RunQueue(deck: deck, states: states, now: now, newPerDay: 15, calendar: utc)
        #expect(queue.next(12).map(\.id) == ["zug"])
        #expect(queue.waitingCount == 0)
    }

    @Test("waiting count is due reviews plus new cards left today")
    func waiting() {
        let states = ["zug": state("zug", .review, dueIn: -60)]
        let queue = RunQueue(deck: deck, states: states, now: now, newPerDay: 5, calendar: utc)
        #expect(queue.waitingCount == 1 + 5)
    }
}

@Suite("Sprint repeats")
struct SprintRepeatTests {
    @Test("a card answered Lagi comes back once at the end of the sprint")
    func repeatsOnce() {
        var sprint = Sprint(cards: Array(SampleDeck.a1.prefix(2)))
        sprint.answer(knewIt: false)
        #expect(sprint.cards.map(\.id) == ["zug", "wohnung", "zug"])
        sprint.answer(knewIt: true)
        sprint.answer(knewIt: false)
        #expect(sprint.isFinished)
        #expect(sprint.cards.count == 3)
    }
}
