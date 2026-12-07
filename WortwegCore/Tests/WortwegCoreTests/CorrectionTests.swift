import Testing

@testable import WortwegCore

@Suite("AI correction")
struct CorrectionTests {
    @Test("drops non-mistakes: empty, unchanged, invented or repeated")
    func filters() {
        let correction = Correction(
            original: "Ich habe ein Kaffee getrinkt.",
            corrected: "Ich habe einen Kaffee getrunken.",
            mistakes: [
                .init(wrong: "ein Kaffee", right: "einen Kaffee", explanation: "Akkusativ maskulin: einen."),
                .init(wrong: "getrinkt", right: "getrunken", explanation: "trinken tidak beraturan."),
                .init(wrong: "Ich", right: "ich", explanation: "huruf besar"),
                .init(wrong: "Tee", right: "Kaffee", explanation: "tidak ada di teks"),
                .init(wrong: "", right: "x", explanation: ""),
                .init(wrong: "getrinkt", right: "getrunken", explanation: "lagi"),
            ],
            note: "Bagus!")
        #expect(correction.mistakes.map(\.right) == ["einen Kaffee", "getrunken"])
        #expect(!correction.isClean)
        #expect(correction.score < 1)
    }

    @Test("a translation instead of a correction is not trusted, and its fixes are dropped")
    func translated() {
        let correction = Correction(
            original: "Ich bin Budi. Ich komme aus Indonesien.",
            corrected: "Saya Budi. Saya berasal dari Indonesia.",
            mistakes: [.init(wrong: "komme", right: "kommt", explanation: "")], note: "")
        #expect(!correction.isTrustworthy)
        #expect(correction.isClean, "'kommt' is not in the corrected text")
    }

    @Test("a clean text scores 1")
    func clean() {
        let correction = Correction(original: "Ich bin Budi.", corrected: "Ich bin Budi.", mistakes: [], note: "")
        #expect(correction.isClean)
        #expect(correction.score == 1)
    }

    @Test("a mistake becomes a card: wrong words as the prompt, right words as the answer")
    func card() {
        let mistake = Correction.Mistake(wrong: "ein Kaffee", right: "einen Kaffee", explanation: "Akkusativ.")
        let card = StudyCard.mistake(id: "m1", mistake, sentence: "Ich möchte einen Kaffee.")
        #expect(card.isMistake)
        #expect(card.gloss == "Perbaiki: ein Kaffee")
        #expect(AnswerChecker.check("einen Kaffee", against: card).verdict.isRight)
    }

    @Test("every unit has a writing task")
    func writing() {
        #expect(Units.a1.allSatisfy { !$0.writing.isEmpty })
    }
}
