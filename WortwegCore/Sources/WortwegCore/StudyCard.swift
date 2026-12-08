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
    /// More sentences using the word, so practice does not repeat one sentence (0053).
    public let examples: [Example]

    /// One more German sentence with its Indonesian meaning.
    public struct Example: Hashable, Codable, Sendable {
        public let de: String
        public let id: String

        public init(de: String, id: String) {
            self.de = de
            self.id = id
        }
    }

    public init(
        id: String,
        article: Article?,
        word: String,
        gloss: String,
        sentenceDE: String,
        sentenceID: String,
        plural: String? = nil,
        tags: [String] = [],
        verified: Bool = false,
        examples: [Example] = []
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
        self.examples = examples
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
            verified: try c.decodeIfPresent(Bool.self, forKey: .verified) ?? false,
            examples: try c.decodeIfPresent([Example].self, forKey: .examples) ?? [])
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

extension StudyCard {
    /// The same card with its sentence swapped for one of its examples (0053): turn 0 is the
    /// main sentence, then each extra in order, round and round. Pass something that grows with
    /// practice, like the review count, so each pass meets another sentence.
    public func usingSentence(_ turn: Int) -> StudyCard {
        guard !examples.isEmpty else { return self }
        let index = ((turn % (examples.count + 1)) + examples.count + 1) % (examples.count + 1)
        guard index > 0 else { return self }
        let example = examples[index - 1]
        return StudyCard(
            id: id, article: article, word: word, gloss: gloss, sentenceDE: example.de, sentenceID: example.id,
            plural: plural, tags: tags, verified: verified, examples: examples)
    }
}
