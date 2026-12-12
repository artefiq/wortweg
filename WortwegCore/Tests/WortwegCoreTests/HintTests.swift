import Testing

@testable import WortwegCore

@Suite("Hint")
struct HintTests {
    let zug = StudyCard(id: "zug", article: .der, word: "Zug", gloss: "kereta", sentenceDE: "", sentenceID: "")
    let machen = StudyCard(id: "machen", article: nil, word: "machen", gloss: "membuat", sentenceDE: "", sentenceID: "")

    @Test("a noun shows its colour, then its start, then the answer")
    func noun() {
        #expect(
            Hint.steps(for: zug, gap: false) == [.articleColor(.der), .firstLetter("der Z…"), .answer("der Zug")])
    }

    @Test("a word without an article, or a gap, starts with the first letter")
    func noArticle() {
        #expect(Hint.steps(for: machen, gap: false) == [.firstLetter("m…"), .answer("machen")])
        #expect(Hint.steps(for: zug, gap: true) == [.firstLetter("Z…"), .answer("Zug")])
    }

    @Test("no hint keeps the rating; a hint caps it at Hard; the answer step is Again")
    func rating() {
        #expect(Hint.rating(.good, used: 0, steps: 3) == .good)
        #expect(Hint.rating(.good, used: 1, steps: 3) == .hard)
        #expect(Hint.rating(.good, used: 2, steps: 3) == .hard)
        #expect(Hint.rating(.hard, used: 2, steps: 3) == .hard)
        #expect(Hint.rating(.again, used: 1, steps: 3) == .again)
        #expect(Hint.rating(.good, used: 3, steps: 3) == .again)
    }
}
