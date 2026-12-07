/// German grammatical gender, shown as the noun's colour.
public enum Article: String, Codable, Sendable, CaseIterable {
    case der, die, das
}

/// One thing to learn: a German word with an example sentence and its Indonesian meaning.
public struct StudyCard: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let article: Article?
    public let word: String
    public let gloss: String
    public let sentenceDE: String
    public let sentenceID: String

    public init(
        id: String,
        article: Article?,
        word: String,
        gloss: String,
        sentenceDE: String,
        sentenceID: String
    ) {
        self.id = id
        self.article = article
        self.word = word
        self.gloss = gloss
        self.sentenceDE = sentenceDE
        self.sentenceID = sentenceID
    }

    /// What is spoken aloud for the card's headword, e.g. "der Zug".
    public var spokenHeadword: String {
        guard let article else { return word }
        return "\(article.rawValue) \(word)"
    }
}
