import Foundation
import SwiftData
import Testing
import WortwegCore

@testable import wortweg

@MainActor
@Suite("Progress store")
struct ProgressStoreTests {
    let container = ProgressStore.container(inMemory: true)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("a fresh store offers new cards in deck order")
    func freshQueue() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(store.nextSprint(at: now).map(\.id) == SampleDeck.a1.map(\.id))
    }

    @Test("answers are scheduled, logged and survive a reload")
    func persists() throws {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        store.record(SampleDeck.a1[0], rating: .good, at: now)
        #expect(store.states["zug"]?.phase == .learning)

        let reloaded = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(reloaded.states["zug"] == store.states["zug"])
        #expect(try container.mainContext.fetchCount(FetchDescriptor<ReviewLog>()) == 1)
    }

    @Test("a card in its learning step leaves the queue until it is due")
    func learningLeavesQueue() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        store.record(SampleDeck.a1[0], rating: .good, at: now)
        #expect(!store.nextSprint(at: now).map(\.id).contains("zug"))
        #expect(store.nextSprint(at: now.addingTimeInterval(601)).first?.id == "zug")
    }

    @Test("day reviews in the log steer today's new-card rate")
    func rateFromLog() {
        for i in 0..<30 {
            container.mainContext.insert(
                ReviewLog(
                    cardID: "c\(i)", rating: .good, reviewedAt: now.addingTimeInterval(-86_400), elapsedDays: 3,
                    phaseBefore: .review))
        }
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(store.newPerDay(at: now) == 25)
    }

    @Test("+5 raises today's limit and is gone tomorrow")
    func bonus() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(store.newPerDay(at: now) == 15)
        store.addMoreNew(at: now)
        #expect(store.newPerDay(at: now) == 20)
        #expect(store.newPerDay(at: now.addingTimeInterval(86_400 * 2)) == 15)
    }

    @Test("study time is saved per strand and per day")
    func studyTime() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        store.addStudy(90, to: .form, at: now)
        store.addStudy(30, to: .form, at: now)
        store.addStudy(-5, to: .input, at: now)
        #expect(store.strandTime(at: now).seconds(.form) == 120)
        #expect(store.strandTime(at: now).seconds(.input) == 0)
        #expect(store.strandTime(at: now.addingTimeInterval(86_400)).seconds(.form) == 0)

        let reloaded = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(reloaded.strandTime(at: now).minutes(.form) == 2)
    }

    @Test("once a card has graduated, its sentence ends the sprint as a dictation")
    func dictationInSprint() {
        let progress = CardProgress(cardID: "brot")
        progress.apply(
            ReviewState(
                cardID: "brot", phase: .review, memory: MemoryState(stability: 3, difficulty: 5),
                due: now.addingTimeInterval(86_400 * 3), lastReview: now, firstSeen: now, reps: 3, lapses: 0))
        container.mainContext.insert(progress)
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        let cards = store.nextSprint(at: now)
        #expect(cards.last?.id == "brot")
        #expect(store.dictationCardID == "brot")
        #expect(cards.filter { $0.id == "brot" }.count == 1)
    }

    @Test("no dictation before anything has graduated")
    func noDictationYet() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        _ = store.nextSprint(at: now)
        #expect(store.dictationCardID == nil)
    }

    @Test("dictations are saved and climb the speed ladder")
    func dictationLadder() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        let card = SampleDeck.a1[0]
        let perfect = Dictation.check(card.sentenceDE, against: card.sentenceDE)
        for i in 0..<3 {
            store.recordDictation(
                card, result: perfect, speed: store.dictationSpeed, at: now.addingTimeInterval(Double(i)))
        }
        #expect(store.dictationSpeed == .normal)
        let reloaded = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(reloaded.dictationSpeed == .normal)
        #expect(reloaded.states[card.id] == nil, "dictation does not reschedule the card")
    }
}
