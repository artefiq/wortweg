import Foundation

/// What the language model returns for a piece of free writing
/// (docs/decisions/0034-ai-correction-and-shadowing.md). Plain data, so it can be tested
/// without the model.
public struct Correction: Sendable, Equatable {
    public struct Mistake: Sendable, Equatable, Codable {
        /// The words as the learner wrote them.
        public let wrong: String
        /// The corrected words.
        public let right: String
        /// Why, in one short Indonesian sentence.
        public let explanation: String

        public init(wrong: String, right: String, explanation: String) {
            self.wrong = wrong
            self.right = right
            self.explanation = explanation
        }
    }

    public let original: String
    public let corrected: String
    public let mistakes: [Mistake]
    /// One encouraging sentence in Indonesian.
    public let note: String

    /// Share of the learner's words a believable correction keeps. A small model sometimes
    /// translates the text instead of correcting it; that keeps almost none.
    public static let minimumKept = 0.5

    /// Keeps only real mistakes: both sides filled, actually different (ignoring case and
    /// spacing), the wrong part really in the text and the right part really in the correction.
    /// Models sometimes list a "mistake" that is not one, or invent text nobody wrote.
    public init(original: String, corrected: String, mistakes: [Mistake], note: String) {
        self.original = original
        self.corrected = corrected
        self.note = note
        let text = Self.fold(original)
        let fixed = Self.fold(corrected)
        var seen: Set<String> = []
        self.mistakes = mistakes.filter { mistake in
            let wrong = Self.fold(mistake.wrong)
            let right = Self.fold(mistake.right)
            guard !wrong.isEmpty, !right.isEmpty, wrong != right, text.contains(wrong), fixed.contains(right),
                !seen.contains(wrong)
            else { return false }
            seen.insert(wrong)
            return true
        }
    }

    /// Nothing to fix.
    public var isClean: Bool { mistakes.isEmpty }

    /// False when the "correction" rewrote most of the text (usually a translation): then it
    /// is not shown as a correction and no cards are made from it.
    public var isTrustworthy: Bool { score >= Self.minimumKept }

    /// Words right, compared with the corrected text, 0…1.
    public var score: Double { Dictation.check(original, against: corrected).score }

    static func fold(_ text: String) -> String {
        text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))
    }
}

extension StudyCard {
    /// A card made from a corrected mistake: the prompt shows the wrong words, the answer is the
    /// right ones, and the corrected sentence is the example. Scheduled by FSRS like any card.
    public static func mistake(id: String, _ mistake: Correction.Mistake, sentence: String) -> StudyCard {
        StudyCard(
            id: id, article: nil, word: mistake.right, gloss: "Perbaiki: \(mistake.wrong)", sentenceDE: sentence,
            sentenceID: mistake.explanation, tags: ["mistake"])
    }

    public var isMistake: Bool { tags.contains("mistake") }
}
