/// A handful of A1 cards used until the real starter deck and FSRS arrive.
/// Marked unverified on purpose: see docs/decisions/0009-bundled-a1-starter-deck.md.
public enum SampleDeck {
    public static let a1: [StudyCard] = [
        StudyCard(
            id: "zug", article: .der, word: "Zug", gloss: "kereta",
            sentenceDE: "Der Zug kommt zu spät.", sentenceID: "Keretanya datang terlambat."),
        StudyCard(
            id: "wohnung", article: .die, word: "Wohnung", gloss: "apartemen",
            sentenceDE: "Die Wohnung ist klein.", sentenceID: "Apartemennya kecil."),
        StudyCard(
            id: "brot", article: .das, word: "Brot", gloss: "roti",
            sentenceDE: "Das Brot ist frisch.", sentenceID: "Rotinya segar."),
        StudyCard(
            id: "bahnhof", article: .der, word: "Bahnhof", gloss: "stasiun",
            sentenceDE: "Wo ist der Bahnhof?", sentenceID: "Di mana stasiunnya?"),
        StudyCard(
            id: "strasse", article: .die, word: "Straße", gloss: "jalan",
            sentenceDE: "Die Straße ist lang.", sentenceID: "Jalannya panjang."),
        StudyCard(
            id: "wasser", article: .das, word: "Wasser", gloss: "air",
            sentenceDE: "Ich brauche Wasser.", sentenceID: "Saya butuh air."),
        StudyCard(
            id: "tuer", article: .die, word: "Tür", gloss: "pintu",
            sentenceDE: "Die Tür ist offen.", sentenceID: "Pintunya terbuka."),
        StudyCard(
            id: "kaffee", article: .der, word: "Kaffee", gloss: "kopi",
            sentenceDE: "Ich trinke einen Kaffee.", sentenceID: "Saya minum kopi."),
    ]
}
