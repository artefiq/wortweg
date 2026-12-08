import Foundation
import Testing

@testable import WortwegCore

@Suite("Answer checker")
struct AnswerCheckerTests {
    func card(_ word: String, _ article: Article? = nil) -> StudyCard {
        StudyCard(
            id: word.lowercased(), article: article, word: word, gloss: "", sentenceDE: "", sentenceID: "",
            tags: article == nil ? ["verb"] : ["noun"])
    }

    func verdict(_ input: String, _ card: StudyCard) -> AnswerCheck.Verdict {
        AnswerChecker.check(input, against: card).verdict
    }

    @Test("exact answer is correct; spaces, case of the article and end punctuation do not matter")
    func exact() {
        let zug = card("Zug", .der)
        #expect(verdict("der Zug", zug) == .correct)
        #expect(verdict("  Der   Zug. ", zug) == .correct)
        #expect(verdict("machen", card("machen")) == .correct)
        #expect(verdict("Machen!", card("machen")) == .correct)
    }

    @Test("ae / oe / ue / ss and a\" count as umlauts and ß")
    func umlautSpellings() {
        #expect(verdict("die Tuer", card("Tür", .die)) == .almost(.umlautSpelling))
        #expect(verdict("die Strasse", card("Straße", .die)) == .almost(.umlautSpelling))
        #expect(verdict("moechten", card("möchten")) == .almost(.umlautSpelling))
        #expect(verdict("die Tu\"r", card("Tür", .die)) == .correct)
    }

    @Test("one-letter slip inside a long word is a typo, not a miss")
    func typo() {
        #expect(verdict("der Bhanhof", card("Bahnhof", .der)) == .almost(.typo))
        #expect(verdict("der Bahnof", card("Bahnhof", .der)) == .almost(.typo))
        #expect(verdict("vrstehen", card("verstehen")) == .almost(.typo))
        #expect(verdict("vertsehen", card("verstehen")) == .almost(.typo))
    }

    @Test("a change in the last two letters is a wrong ending")
    func ending() {
        #expect(verdict("mache", card("machen")) == .wrong(.ending))
        #expect(verdict("der Tische", card("Tisch", .der)) == .wrong(.ending))
        #expect(verdict("verstehn", card("verstehen")) == .wrong(.ending))
    }

    @Test("on a noun only added letters at the end are an ending; a slip is a typo")
    func nounEnding() {
        #expect(verdict("der Man", card("Mann", .der)) == .almost(.typo))
        #expect(verdict("der Kaffe", card("Kaffee", .der)) == .almost(.typo))
        #expect(verdict("der Bahnhfo", card("Bahnhof", .der)) == .almost(.typo))
    }

    @Test("short words get no typo tolerance")
    func shortWords() {
        #expect(verdict("der Zig", card("Zug", .der)) == .wrong(.other))
        #expect(verdict("die Tur", card("Tür", .die)) == .wrong(.other))
    }

    @Test("a wrong or missing article is wrong even when the noun is right")
    func article() {
        #expect(verdict("die Zug", card("Zug", .der)) == .wrong(.article))
        #expect(verdict("Zug", card("Zug", .der)) == .wrong(.article))
        #expect(verdict("das Bahnhof", card("Bahnhof", .der)) == .wrong(.article))
    }

    @Test("a lowercase noun is accepted but flagged")
    func nounCase() {
        #expect(verdict("der zug", card("Zug", .der)) == .almost(.nounCase))
        #expect(verdict("hallo", card("Hallo")) == .correct)
    }

    @Test("something else entirely is wrong")
    func other() {
        #expect(verdict("der Kaffee", card("Zug", .der)) == .wrong(.other))
        #expect(verdict("", card("Zug", .der)) == .wrong(.other))
    }

    @Test("verdicts map to FSRS ratings")
    func ratings() {
        #expect(AnswerCheck.Verdict.correct.rating == .good)
        #expect(AnswerCheck.Verdict.almost(.umlautSpelling).rating == .good)
        #expect(AnswerCheck.Verdict.almost(.typo).rating == .hard)
        #expect(AnswerCheck.Verdict.almost(.nounCase).rating == .hard)
        #expect(AnswerCheck.Verdict.wrong(.article).rating == .again)
    }

    @Test("the expected answer includes the article")
    func expected() {
        #expect(AnswerChecker.check("x", against: card("Zug", .der)).expected == "der Zug")
        #expect(AnswerChecker.check("x", against: card("machen")).expected == "machen")
    }
}

@Suite("Answer mode")
struct AnswerModeTests {
    @Test("new cards are encoded, learning cards recognised, review cards produced")
    func byPhase() {
        let date = Date.distantPast
        func state(_ phase: ReviewPhase) -> ReviewState {
            ReviewState(
                cardID: "x", phase: phase, memory: nil, due: date, lastReview: nil, firstSeen: nil, reps: 0, lapses: 0)
        }
        #expect(AnswerMode.for(nil) == .encode)
        #expect(AnswerMode.for(state(.new)) == .encode)
        #expect(AnswerMode.for(state(.learning)) == .recognize)
        #expect(AnswerMode.for(state(.relearning)) == .recognize)
        #expect(AnswerMode.for(state(.review)) == .produce)
    }

    @Test("a word forgotten four times is met again like a new word while it is relearned")
    func hardWord() {
        func state(_ phase: ReviewPhase, lapses: Int) -> ReviewState {
            ReviewState(
                cardID: "x", phase: phase, memory: nil, due: .distantPast, lastReview: nil, firstSeen: nil, reps: 9,
                lapses: lapses)
        }
        #expect(AnswerMode.hardWordLapses == 4)
        #expect(AnswerMode.for(state(.relearning, lapses: 3)) == .recognize)
        #expect(AnswerMode.for(state(.relearning, lapses: 4)) == .encode)
        #expect(AnswerMode.for(state(.review, lapses: 6)) == .produce)
    }
}
