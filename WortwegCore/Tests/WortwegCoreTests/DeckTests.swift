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
