import Foundation

/// The result of checking one typed answer.
public struct AnswerCheck: Sendable, Equatable {
    public enum Note: Sendable, Equatable {
        /// Typed `ae`, `oe`, `ue` or `ss` for ä, ö, ü or ß. Counted as right.
        case umlautSpelling
        /// One slipped, missing, extra or swapped letter away from the end. Counted as right, rated Hard.
        case typo
        /// A noun written in lowercase. German capitalises every noun, so rated Hard.
        case nounCase
        /// The noun is right but its article is wrong or missing. Rated Hard, so the word comes
        /// back sooner without counting as forgotten (0056).
        case article
    }

    public enum Reason: Sendable, Equatable {
        /// The difference is in the last two letters, where German endings live. On nouns (shown in
        /// their base form) only added letters count, e.g. "Tische" for "Tisch"; a slip is a typo.
        case ending
        case other
    }

    public enum Verdict: Sendable, Equatable {
        case correct
        case almost(Note)
        case wrong(Reason)

        public var isRight: Bool {
            if case .wrong = self { return false }
            return true
        }

        public var rating: Rating {
            switch self {
            case .correct, .almost(.umlautSpelling): .good
            case .almost: .hard
            case .wrong: .again
            }
        }
    }

    public let verdict: Verdict
    /// What should have been typed, e.g. "der Zug".
    public let expected: String

    public init(verdict: Verdict, expected: String) {
        self.verdict = verdict
        self.expected = expected
    }
}

/// Grades typed German: lenient on keyboard noise, strict on endings, and a wrong article on a
/// right noun is flagged but not counted as forgotten
/// (docs/decisions/0005-answer-modes.md, 0023-typed-answers.md, 0056).
public enum AnswerChecker {
    static let articles: Set<String> = ["der", "die", "das"]

    public static func check(_ input: String, against card: StudyCard) -> AnswerCheck {
        let expected = card.article.map { "\($0.rawValue) \(card.word)" } ?? card.word
        let given = normalize(input)
        let isNoun = card.article != nil

        guard isNoun, let article = card.article else {
            return AnswerCheck(verdict: compare(given, card.word, isNoun: false), expected: expected)
        }
        var tokens = given.split(separator: " ").map(String.init)
        let givenArticle = tokens.first.map { $0.lowercased() }.flatMap { articles.contains($0) ? $0 : nil }
        if givenArticle != nil { tokens.removeFirst() }

        let noun = compare(tokens.joined(separator: " "), card.word, isNoun: true)
        guard noun.isRight else { return AnswerCheck(verdict: noun, expected: expected) }
        guard givenArticle == article.rawValue else {
            return AnswerCheck(verdict: .almost(.article), expected: expected)
        }
        return AnswerCheck(verdict: noun, expected: expected)
    }

    /// A gap in the card's sentence (0052): the word alone is the answer. A typed article is
    /// allowed and ignored, because the sentence may use another one ("ein Zug").
    public static func checkWord(_ input: String, against card: StudyCard) -> AnswerCheck {
        var tokens = normalize(input).split(separator: " ").map(String.init)
        if tokens.count > 1, let first = tokens.first, articles.contains(first.lowercased()) { tokens.removeFirst() }
        let verdict = compare(tokens.joined(separator: " "), card.word, isNoun: card.article != nil)
        return AnswerCheck(verdict: verdict, expected: card.word)
    }

    /// Trims, collapses spaces, drops end punctuation and turns `a"` into `ä`.
    static func normalize(_ input: String) -> String {
        var text = input.precomposedStringWithCanonicalMapping
        for (plain, umlaut) in [("a\"", "ä"), ("o\"", "ö"), ("u\"", "ü"), ("A\"", "Ä"), ("O\"", "Ö"), ("U\"", "Ü")] {
            text = text.replacingOccurrences(of: plain, with: umlaut)
        }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".!?")))
        return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func compare(_ given: String, _ expected: String, isNoun: Bool) -> AnswerCheck.Verdict {
        guard !given.isEmpty else { return .wrong(.other) }
        if given == expected { return .correct }
        if given.lowercased() == expected.lowercased() {
            let lowercaseNoun = isNoun && given.first?.isLowercase == true
            return lowercaseNoun ? .almost(.nounCase) : .correct
        }
        if given.lowercased() == foldUmlauts(expected).lowercased() { return .almost(.umlautSpelling) }

        let a = Array(given.lowercased())
        let b = Array(expected.lowercased())
        guard b.count >= 4, editDistance(a, b) == 1 else { return .wrong(.other) }
        let touchesEnd = commonSuffix(a, b) < 2
        let isEnding = touchesEnd && (!isNoun || a.count > b.count)
        return isEnding ? .wrong(.ending) : .almost(.typo)
    }

    static func foldUmlauts(_ text: String) -> String {
        var folded = text
        for (umlaut, plain) in [
            ("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("Ä", "Ae"), ("Ö", "Oe"), ("Ü", "Ue"), ("ß", "ss"),
        ] {
            folded = folded.replacingOccurrences(of: umlaut, with: plain)
        }
        return folded
    }

    /// Optimal string alignment distance: insert, delete, substitute, or swap two neighbours.
    static func editDistance(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty || b.isEmpty { return max(a.count, b.count) }
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                d[i][j] = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1)
                }
            }
        }
        return d[a.count][b.count]
    }

    static func commonSuffix(_ a: [Character], _ b: [Character]) -> Int {
        var count = 0
        while count < min(a.count, b.count), a[a.count - 1 - count] == b[b.count - 1 - count] { count += 1 }
        return count
    }
}

/// How a card is answered, chosen from where it is in its life (0023).
public enum AnswerMode: Sendable, Equatable {
    /// First meeting: see and hear it, then type it once from the audio.
    case encode
    /// The 10-minute check: see the German, pick its meaning out of four (0057).
    case recognize
    /// Day-interval reviews: see the Indonesian, type the German.
    case produce
    /// The card's example sentence is heard and typed in full (0026). Chosen by the sprint
    /// builder, never by phase, so `for(_:)` never returns it.
    case dictate
    /// Hear one word of a minimal pair, tap which one (0028). Chosen by the sprint builder.
    case discriminate
    /// Output: read the Indonesian sentence, write it in German (0029). Chosen by the output run.
    case translate
    /// A day review as a gap: the card's German sentence with the word blanked out (0052).
    case cloze

    /// Forgotten this many times, a word is a hard word: while it is relearned it is met again
    /// like a new one instead of only recognised (0048).
    public static let hardWordLapses = 4

    /// Every fourth day review is a variant, so a word is not only ever recalled from its
    /// Indonesian gloss (0052): reps 3, 11, 19… are a gap in the sentence (when the sentence
    /// holds the word as written), reps 7, 15, 23… show the German to recall the meaning.
    public static func `for`(_ state: ReviewState?, card: StudyCard) -> AnswerMode {
        let base = self.for(state)
        guard base == .produce, let reps = state?.reps else { return base }
        switch reps % 8 {
        case 3: return Cloze.blank(card) == nil ? .produce : .cloze
        case 7: return .recognize
        default: return .produce
        }
    }

    public static func `for`(_ state: ReviewState?) -> AnswerMode {
        switch state?.phase ?? .new {
        case .new: .encode
        case .relearning where (state?.lapses ?? 0) >= hardWordLapses: .encode
        case .learning, .relearning: .recognize
        case .review: .produce
        }
    }
}

/// Gaps in example sentences (0052).
public enum Cloze {
    public static let gap = "____"

    /// The card's German sentence with its word replaced by a gap, matched as a whole word in
    /// any case. Nil when the sentence only has another form of the word.
    public static func blank(_ card: StudyCard) -> String? {
        let pattern = "(?<![\\p{L}])" + NSRegularExpression.escapedPattern(for: card.word) + "(?![\\p{L}])"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let sentence = card.sentenceDE
        let range = NSRange(sentence.startIndex..., in: sentence)
        guard let match = regex.firstMatch(in: sentence, range: range), let found = Range(match.range, in: sentence)
        else { return nil }
        return sentence.replacingCharacters(in: found, with: gap)
    }
}
