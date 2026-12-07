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

    @Test("a fresh store offers new cards in deck order, with one minimal pair in the middle")
    func freshQueue() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        let sprint = store.nextSprint(at: now)
        #expect(sprint.filter { !$0.isPairSlot }.map(\.id) == SampleDeck.a1.map(\.id))
        #expect(sprint.filter(\.isPairSlot).count == 1)
        #expect(sprint[sprint.count / 2].isPairSlot)
        #expect(store.pairQuestion != nil)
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

    /// Fresh settings per test, so the episode counter and timer never leak between tests.
    func freshDefaults() -> UserDefaults {
        let suite = "wortweg.tests.\(UUID().uuidString)"
        return UserDefaults(suiteName: suite) ?? .standard
    }

    @Test("a watch counts its minutes as input and moves the episodes on")
    func watch() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1, defaults: freshDefaults())
        #expect(store.assignment.title == "Nicos Weg A1 · Folge 1–3")
        store.startWatching(at: now)
        #expect(store.watchedMinutes(at: now.addingTimeInterval(18 * 60)) == 18)
        store.finishWatching(minutes: 18, episodes: 2, sentences: [], at: now.addingTimeInterval(18 * 60))
        #expect(store.watchStartedAt == nil)
        #expect(store.strandTime(at: now).minutes(.input) == 18)
        #expect(store.assignment.title == "Nicos Weg A1 · Folge 3–5")
    }

    @Test("an open watch survives a relaunch")
    func watchSurvivesRelaunch() {
        let defaults = freshDefaults()
        ProgressStore(context: container.mainContext, deck: SampleDeck.a1, defaults: defaults).startWatching(at: now)
        let relaunched = ProgressStore(context: container.mainContext, deck: SampleDeck.a1, defaults: defaults)
        #expect(relaunched.watchStartedAt == now)
    }

    @Test("captured sentences are dictated from the next day, before card sentences")
    func capturedDictation() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1, defaults: freshDefaults())
        store.finishWatching(minutes: 10, episodes: 3, sentences: ["Wo ist der Bahnhof?"], at: now)
        _ = store.nextSprint(at: now)
        #expect(store.dictationCardID == nil, "not on the same day")

        let tomorrow = now.addingTimeInterval(86_400)
        let cards = store.nextSprint(at: tomorrow)
        #expect(cards.last?.sentenceDE == "Wo ist der Bahnhof?")
        #expect(store.dictationCardID == cards.last?.id)

        let reloaded = ProgressStore(context: container.mainContext, deck: SampleDeck.a1, defaults: freshDefaults())
        #expect(reloaded.capturedForDictation(at: tomorrow).map(\.sentenceDE) == ["Wo ist der Bahnhof?"])
    }

    @Test("pair answers are saved and steer the next pair")
    func pairs() throws {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        _ = store.nextSprint(at: now)
        let question = try #require(store.pairQuestion)
        store.recordPair(question, correct: true, at: now)
        let reloaded = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(reloaded.pairHistory.map(\.pairID) == [question.pair.id])
        _ = reloaded.nextSprint(at: now)
        #expect(reloaded.pairQuestion?.pair.contrast != question.pair.contrast, "contrasts take turns")
    }

    @Test("output picks met cards and remembers what was written; it never touches the schedule")
    func output() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(store.outputSprint().isEmpty)
        store.record(SampleDeck.a1[0], rating: .good, at: now)
        store.record(SampleDeck.a1[1], rating: .good, at: now)
        #expect(store.outputSprint().map(\.id) == ["zug", "wohnung"])
        let before = store.states
        store.recordOutput(SampleDeck.a1[0], score: 1, at: now)
        #expect(store.states == before)
        #expect(store.outputSprint().map(\.id) == ["wohnung", "zug"])
    }

    @Test("fluency waits for five known words; the best pace survives a reload")
    func fluency() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(store.fluencySprint().isEmpty)
        #if DEBUG
            store.seedKnown(5, at: now)
            #expect(store.fluencySprint().count == 5)
        #endif
        #expect(store.recordPace(12.5, at: now))
        #expect(!store.recordPace(10, at: now))
        #expect(ProgressStore(context: container.mainContext, deck: SampleDeck.a1).bestPace == 12.5)
    }
}
