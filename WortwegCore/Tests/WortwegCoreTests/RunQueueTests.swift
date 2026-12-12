import Foundation
import Testing

@testable import WortwegCore

@Suite("Run queue")
struct RunQueueTests {
    let deck = SampleDeck.a1
    let now = Date(timeIntervalSince1970: 1_800_000_000)  // 08:00 UTC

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
        let queue = RunQueue(deck: deck, states: states, now: now)
        let ids = queue.next(12).map(\.id)
        #expect(Array(ids.prefix(2)) == ["zug", "brot"])
        #expect(!ids.contains("tuer"))
        #expect(ids.dropFirst(2).first == "wohnung")
    }

    @Test("new cards fill only the free places among words being learned (0059)")
    func learningLimit() {
        let states = [
            "zug": state("zug", .learning, dueIn: 300),
            "wohnung": state("wohnung", .relearning, dueIn: -60),
            "brot": state("brot", .review, dueIn: 86_400),
        ]
        let queue = RunQueue(deck: deck, states: states, now: now, learningLimit: 4)
        #expect(queue.learningCount == 2)
        #expect(queue.next(12).map(\.id) == ["wohnung", "bahnhof", "strasse"])
    }

    @Test("with the limit full, no new words come in, however many days pass")
    func limitFull() {
        var states: [String: ReviewState] = [:]
        for card in deck.prefix(3) { states[card.id] = state(card.id, .learning, dueIn: -60) }
        let queue = RunQueue(deck: deck, states: states, now: now.addingTimeInterval(86_400 * 3), learningLimit: 3)
        #expect(queue.fresh.isEmpty)
        #expect(queue.due.count == 3)
    }

    @Test("words waiting in their step are not pulled ahead; the queue says when they come back")
    func settling() {
        var states: [String: ReviewState] = [:]
        for card in deck { states[card.id] = state(card.id, .review, dueIn: 86_400) }
        states["zug"] = state("zug", .learning, dueIn: 300)
        states["brot"] = state("brot", .relearning, dueIn: 120)
        let queue = RunQueue(deck: deck, states: states, now: now)
        #expect(queue.next(12).isEmpty)
        #expect(queue.isSettling)
        #expect(queue.nextLearningDue == now.addingTimeInterval(120))
    }

    @Test("waiting count is due reviews plus the new words that fit")
    func waiting() {
        let states = ["zug": state("zug", .review, dueIn: -60)]
        let queue = RunQueue(deck: deck, states: states, now: now, learningLimit: 5)
        #expect(queue.waitingCount == 1 + 5)
        #expect(!queue.isSettling)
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
