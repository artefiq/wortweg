import Foundation
import Testing

@testable import WortwegCore

@Suite("A1 deck")
struct DeckTests {
    let deck = Deck.a1

    @Test("loads about 300 cards from ten themes")
    func size() throws {
        #expect(deck.count >= 300)
        #expect(try Deck.loadThemes(folder: "a1").count == 10)
        #expect(Deck.a1Themes.count == 10)
    }

    @Test("ids are unique")
    func uniqueIDs() {
        #expect(Set(deck.map(\.id)).count == deck.count)
    }

    @Test("every noun has an article; nothing else has one")
    func articles() {
        for card in deck {
            #expect((card.article != nil) == card.tags.contains("noun"), "\(card.id)")
        }
    }

    @Test("no card is marked verified until a tutor checks it")
    func unverified() {
        #expect(deck.allSatisfy { !$0.verified })
    }

    @Test("every card has a meaning and both sentences")
    func complete() {
        for card in deck {
            #expect(!card.gloss.isEmpty && !card.sentenceDE.isEmpty && !card.sentenceID.isEmpty, "\(card.id)")
        }
    }

    @Test("themes are interleaved one card at a time")
    func interleaved() {
        #expect(deck.prefix(3).map(\.id) == ["hallo", "mann", "brot"])
    }

    @Test("interleaving keeps every card when themes differ in length")
    func interleaveUneven() {
        let a = Array(SampleDeck.a1.prefix(3))
        let b = Array(SampleDeck.a1.suffix(1))
        #expect(Deck.interleave([a, b]).map(\.id) == ["zug", "kaffee", "wohnung", "brot"])
    }
}

@Suite("Extra example sentences")
struct ExampleSentenceTests {
    @Test("a card reads its extra sentences, and a file without them still loads")
    func decode() throws {
        let json = """
            [{"id": "zug", "article": "der", "word": "Zug", "gloss": "kereta",
              "sentenceDE": "Der Zug kommt.", "sentenceID": "Keretanya datang.",
              "examples": [{"de": "Ich nehme den Zug.", "id": "Saya naik kereta."}]},
             {"id": "ja", "word": "ja", "gloss": "ya", "sentenceDE": "Ja.", "sentenceID": "Ya."}]
            """
        let cards = try JSONDecoder().decode([StudyCard].self, from: Data(json.utf8))
        #expect(cards[0].examples == [StudyCard.Example(de: "Ich nehme den Zug.", id: "Saya naik kereta.")])
        #expect(cards[1].examples.isEmpty)
    }

    @Test("turns rotate through the main sentence and the extras, keeping the card's id")
    func rotate() {
        let card = StudyCard(
            id: "zug", article: .der, word: "Zug", gloss: "kereta", sentenceDE: "Der Zug kommt.",
            sentenceID: "Keretanya datang.",
            examples: [.init(de: "Ich nehme den Zug.", id: "Saya naik kereta."), .init(de: "Wo ist der Zug?", id: "")])
        #expect(card.usingSentence(0).sentenceDE == "Der Zug kommt.")
        #expect(card.usingSentence(1).sentenceDE == "Ich nehme den Zug.")
        #expect(card.usingSentence(1).sentenceID == "Saya naik kereta.")
        #expect(card.usingSentence(5).sentenceDE == "Wo ist der Zug?")
        #expect(card.usingSentence(4).id == "zug")
        let plain = StudyCard(id: "ja", article: nil, word: "ja", gloss: "ya", sentenceDE: "Ja.", sentenceID: "Ya.")
        #expect(plain.usingSentence(3) == plain)
    }

    @Test("every extra sentence in the A1 deck has both languages")
    func bundled() {
        let extras = Deck.a1.flatMap(\.examples)
        #expect(extras.allSatisfy { !$0.de.isEmpty && !$0.id.isEmpty })
    }
}
