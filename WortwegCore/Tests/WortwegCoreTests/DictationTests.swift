import Foundation
import Testing

@testable import WortwegCore

@Suite("Dictation diff")
struct DictationDiffTests {
    func kinds(_ expected: String, _ typed: String) -> [Dictation.Mark.Kind] {
        Dictation.check(typed, against: expected).marks.map(\.kind)
    }

    @Test("an exact copy is all correct and scores 1")
    func exact() {
        let result = Dictation.check("Das Brot ist frisch.", against: "Das Brot ist frisch.")
        #expect(result.marks.allSatisfy { $0.kind == .correct })
        #expect(result.score == 1)
        #expect(result.isPerfect)
    }

    @Test("punctuation and extra spaces are ignored")
    func punctuation() {
        #expect(Dictation.check("das brot ,ist  frisch", against: "Das Brot ist frisch.").score == 1)
        #expect(Dictation.check("Wie geht's dir", against: "Wie geht's dir?").isPerfect)
    }

    @Test("umlauts typed as ae oe ue ss or a\" count as right")
    func umlauts() {
        #expect(
            Dictation.check("Ich muss fuer die Pruefung lernen", against: "Ich muss für die Prüfung lernen.").isPerfect)
        #expect(Dictation.check("Die Tu\"r ist offen", against: "Die Tür ist offen.").isPerfect)
        #expect(Dictation.check("Ich heisse Anna", against: "Ich heiße Anna.").isPerfect)
    }

    @Test("wrong case counts but is marked, because German capitalises nouns")
    func miscased() {
        let result = Dictation.check("das brot ist frisch", against: "Das Brot ist frisch.")
        #expect(result.marks.map(\.kind) == [.miscased, .miscased, .correct, .correct])
        #expect(result.score == 1)
        #expect(!result.isPerfect)
    }

    @Test("a misheard word is wrong and shows what was typed")
    func wrongWord() {
        let result = Dictation.check("Das Boot ist frisch", against: "Das Brot ist frisch.")
        #expect(result.marks.map(\.kind) == [.correct, .wrong, .correct, .correct])
        #expect(result.marks[1].typed == "Boot")
        #expect(result.marks[1].expected == "Brot")
        #expect(result.score == 0.75)
    }

    @Test("spelling counts: one wrong letter is a wrong word")
    func spelling() {
        #expect(kinds("Die Wohnung ist groß.", "Die Wonung ist groß") == [.correct, .wrong, .correct, .correct])
    }

    @Test("a left-out word is missing; an added word is extra and does not score")
    func missingAndExtra() {
        #expect(kinds("Das Brot ist frisch.", "Das Brot frisch") == [.correct, .correct, .missing, .correct])
        let extra = Dictation.check("Das Brot ist sehr frisch", against: "Das Brot ist frisch.")
        #expect(extra.marks.map(\.kind) == [.correct, .correct, .correct, .extra, .correct])
        #expect(extra.score == 1)
        #expect(!extra.isPerfect)
    }

    @Test("an empty answer scores 0 with every word missing")
    func empty() {
        let result = Dictation.check("", against: "Das Brot ist frisch.")
        #expect(result.score == 0)
        #expect(result.marks.allSatisfy { $0.kind == .missing })
    }

    @Test("marks keep the original spelling and punctuation for display")
    func display() {
        let result = Dictation.check("das brot ist frisch", against: "Das Brot ist frisch.")
        #expect(result.marks.last?.expected == "frisch.")
    }
}

@Suite("Dictation speed ladder")
struct DictationLadderTests {
    @Test("starts slow")
    func start() {
        #expect(DictationSpeed.current(after: []) == .slow)
    }

    @Test("three in a row at 90% or better moves up one step")
    func moveUp() {
        let good = [(0.75, 1.0), (0.75, 0.9), (0.75, 0.95)].map(DictationSpeed.Attempt.init)
        #expect(DictationSpeed.current(after: good) == .normal)
    }

    @Test("a miss resets the run")
    func reset() {
        let attempts = [(0.75, 1.0), (0.75, 1.0), (0.75, 0.8), (0.75, 1.0), (0.75, 1.0)]
            .map(DictationSpeed.Attempt.init)
        #expect(DictationSpeed.current(after: attempts) == .slow)
    }

    @Test("climbs to native and stays there")
    func top() {
        let attempts =
            (Array(repeating: (0.75, 1.0), count: 3) + Array(repeating: (1.0, 1.0), count: 3)
            + Array(repeating: (1.15, 1.0), count: 5)).map(DictationSpeed.Attempt.init)
        #expect(DictationSpeed.current(after: attempts) == .native)
    }

    @Test("attempts at another speed do not count toward this one")
    func otherSpeeds() {
        let attempts = [(0.75, 1.0), (1.0, 1.0), (0.75, 1.0), (0.75, 1.0)].map(DictationSpeed.Attempt.init)
        #expect(DictationSpeed.current(after: attempts) == .normal)
    }
}

@Suite("Dictation pick")
struct DictationPickTests {
    let deck = SampleDeck.a1
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func state(_ id: String, _ phase: ReviewPhase) -> ReviewState {
        ReviewState(
            cardID: id, phase: phase, memory: MemoryState(stability: 3, difficulty: 5), due: now,
            lastReview: now, firstSeen: now, reps: 2, lapses: 0)
    }

    @Test("nothing to dictate until a card has graduated to day reviews")
    func nothingYet() {
        let states = [deck[0].id: state(deck[0].id, .learning)]
        #expect(Dictation.pick(deck: deck, states: states, excluding: [], lastDictated: [:]) == nil)
    }

    @Test("picks a graduated card not in the sprint, never dictated first, then oldest")
    func order() {
        let ids = deck.prefix(3).map(\.id)
        let states = Dictionary(uniqueKeysWithValues: ids.map { ($0, state($0, .review)) })
        let pick = Dictation.pick(
            deck: deck, states: states, excluding: [ids[0]], lastDictated: [ids[1]: now])
        #expect(pick?.id == ids[2])
        let next = Dictation.pick(
            deck: deck, states: states, excluding: [ids[0]],
            lastDictated: [ids[1]: now, ids[2]: now.addingTimeInterval(60)])
        #expect(next?.id == ids[1])
    }

    @Test("captured sentences come before card sentences, and count without any graduated card")
    func captured() {
        let line = StudyCard.captured(id: "capture-1", sentence: "Ich heiße Nico.")
        #expect(
            Dictation.pick(deck: deck, states: [:], captured: [line], excluding: [], lastDictated: [:])?.id
                == "capture-1")
        let states = [deck[0].id: state(deck[0].id, .review)]
        #expect(
            Dictation.pick(deck: deck, states: states, captured: [line], excluding: [], lastDictated: [:])?.id
                == "capture-1")
        #expect(
            Dictation.pick(
                deck: deck, states: states, captured: [line], excluding: [], lastDictated: ["capture-1": now])?.id
                == deck[0].id)
    }
}
