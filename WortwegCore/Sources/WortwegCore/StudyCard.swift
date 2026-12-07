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
    /// Plural form without article, e.g. "Züge". Nil for non-nouns and nouns without a plural.
    public let plural: String?
    /// Part of speech and grammar notes, e.g. ["verb", "irregular", "separable"].
    public let tags: [String]
    /// False until a tutor has checked it (docs/decisions/0009-bundled-a1-starter-deck.md).
    public let verified: Bool

    public init(
        id: String,
        article: Article?,
        word: String,
        gloss: String,
        sentenceDE: String,
        sentenceID: String,
        plural: String? = nil,
        tags: [String] = [],
        verified: Bool = false
    ) {
        self.id = id
        self.article = article
        self.word = word
        self.gloss = gloss
        self.sentenceDE = sentenceDE
        self.sentenceID = sentenceID
        self.plural = plural
        self.tags = tags
        self.verified = verified
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decode(String.self, forKey: .id),
            article: try c.decodeIfPresent(Article.self, forKey: .article),
            word: try c.decode(String.self, forKey: .word),
            gloss: try c.decode(String.self, forKey: .gloss),
            sentenceDE: try c.decode(String.self, forKey: .sentenceDE),
            sentenceID: try c.decode(String.self, forKey: .sentenceID),
            plural: try c.decodeIfPresent(String.self, forKey: .plural),
            tags: try c.decodeIfPresent([String].self, forKey: .tags) ?? [],
            verified: try c.decodeIfPresent(Bool.self, forKey: .verified) ?? false)
    }

    /// What is spoken aloud for the card's headword, e.g. "der Zug".
    public var spokenHeadword: String {
        guard let article else { return word }
        return "\(article.rawValue) \(word)"
    }
}

extension StudyCard {
    /// "die Züge", shown after the meaning is revealed.
    public var spokenPlural: String? {
        plural.map { "die \($0)" }
    }
}

extension StudyCard {
    /// A sentence captured from input (0027), carried as a card so it can be dictated like any
    /// other. It has no headword or translation, and it is never scheduled by FSRS.
    public static func captured(id: String, sentence: String) -> StudyCard {
        StudyCard(id: id, article: nil, word: "", gloss: "", sentenceDE: sentence, sentenceID: "", tags: ["captured"])
    }

    public var isCaptured: Bool { tags.contains("captured") }
}

extension StudyCard {
    /// Stands in for a minimal-pair question inside a sprint (0028). The question itself
    /// (which pair, which word is played) is kept by whoever built the sprint.
    public static func pairSlot(id: String) -> StudyCard {
        StudyCard(id: id, article: nil, word: "", gloss: "", sentenceDE: "", sentenceID: "", tags: ["pair"])
    }

    public var isPairSlot: Bool { tags.contains("pair") }
}
