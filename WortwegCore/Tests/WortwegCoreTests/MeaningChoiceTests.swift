import Testing

@testable import WortwegCore

@Suite("Meaning choice")
struct MeaningChoiceTests {
    func card(_ id: String, _ gloss: String, noun: Bool = true) -> StudyCard {
        StudyCard(
            id: id, article: noun ? .der : nil, word: id.capitalized, gloss: gloss, sentenceDE: "", sentenceID: "")
    }

    let zug = StudyCard(id: "zug", article: .der, word: "Zug", gloss: "kereta", sentenceDE: "", sentenceID: "")

    @Test("four distinct meanings, one of them right")
    func shape() {
        let deck = [zug] + (1...10).map { card("w\($0)", "arti \($0)") }
        let q = MeaningChoice.question(for: zug, deck: deck, met: [], themeOf: [:], seed: 1)
        #expect(q.options.count == 4)
        #expect(Set(q.options).count == 4)
        #expect(q.options[q.answer] == "kereta")
        #expect(q.isCorrect(q.answer))
    }

    @Test("words already met are picked before unseen ones")
    func metFirst() {
        let deck = [zug] + (1...10).map { card("w\($0)", "arti \($0)") }
        let q = MeaningChoice.question(for: zug, deck: deck, met: ["w8", "w9", "w10"], themeOf: [:], seed: 7)
        #expect(Set(q.options) == ["kereta", "arti 8", "arti 9", "arti 10"])
    }

    @Test("among met words, the same theme and kind come first")
    func themeAndKind() {
        let deck = [
            zug, card("bus", "bus"), card("bahnhof", "stasiun"), card("ticket", "tiket"),
            card("essen", "makan", noun: false),
            card("brot", "roti"),
        ]
        let themes = ["zug": "reise", "bus": "reise", "bahnhof": "reise", "ticket": "reise", "brot": "essen"]
        let met: Set<String> = ["bus", "bahnhof", "ticket", "essen", "brot"]
        let q = MeaningChoice.question(for: zug, deck: deck, met: met, themeOf: themes, seed: 3)
        #expect(Set(q.options) == ["kereta", "bus", "stasiun", "tiket"])
    }

    @Test("a word sharing the right meaning is never a distractor")
    func noSameMeaning() {
        let deck = [zug, card("bahn", "kereta"), card("a", "satu"), card("b", "dua"), card("c", "tiga")]
        let q = MeaningChoice.question(for: zug, deck: deck, met: ["bahn"], themeOf: [:], seed: 2)
        #expect(q.options.filter { $0 == "kereta" }.count == 1)
    }

    @Test("the same seed gives the same question; another turn may differ")
    func stable() {
        let deck = [zug] + (1...20).map { card("w\($0)", "arti \($0)") }
        let a = MeaningChoice.question(
            for: zug, deck: deck, met: [], themeOf: [:], seed: MeaningChoice.seed("zug", turn: 2))
        let b = MeaningChoice.question(
            for: zug, deck: deck, met: [], themeOf: [:], seed: MeaningChoice.seed("zug", turn: 2))
        #expect(a == b)
        #expect(MeaningChoice.seed("zug", turn: 2) != MeaningChoice.seed("zug", turn: 3))
    }

    @Test("a tiny deck still asks, with fewer options")
    func tinyDeck() {
        let q = MeaningChoice.question(for: zug, deck: [zug, card("a", "satu")], met: [], themeOf: [:], seed: 1)
        #expect(Set(q.options) == ["kereta", "satu"])
    }
}
