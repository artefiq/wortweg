import Foundation

/// Word-level marking of a dictation (docs/decisions/0026-dictation.md).
///
/// Strict on what dictation trains (hearing and spelling every word), lenient on keyboard noise:
/// punctuation, spacing and umlauts typed as `ae` / `a"` never cost a word.
public enum Dictation {
    public struct Mark: Sendable, Equatable {
        public enum Kind: Sendable, Equatable {
            case correct
            /// Right word, wrong capital letter. Counts, but is shown, because German nouns are capitalised.
            case miscased
            /// Heard something else, or spelled it wrong.
            case wrong
            /// Not typed at all.
            case missing
            /// Typed but not in the sentence. Does not lower the score, but stops it being perfect.
            case extra
        }

        /// The word as written in the sentence, punctuation included. Nil for extra words.
        public let expected: String?
        /// What was typed for it. Nil for missing words.
        public let typed: String?
        public let kind: Kind

        public var counts: Bool { kind == .correct || kind == .miscased }
    }

    public struct Result: Sendable, Equatable {
        public let marks: [Mark]
        /// Share of the sentence's words got right, 0…1.
        public let score: Double

        public var isPerfect: Bool { marks.allSatisfy { $0.kind == .correct } }
    }

    public static func check(_ typed: String, against sentence: String) -> Result {
        let expected = words(sentence)
        let given = words(typed)
        let pairs = longestCommonRun(expected.map { key($0, keepCase: false) }, given.map { key($0, keepCase: false) })

        var marks: [Mark] = []
        var e = 0
        var g = 0
        for (pe, pg) in pairs + [(expected.count, given.count)] {
            // Words between two matches: pair them up as wrong, the rest are missing or extra.
            let gapE = Array(expected[e..<pe])
            let gapG = Array(given[g..<pg])
            for i in 0..<max(gapE.count, gapG.count) {
                switch (gapE[safe: i], gapG[safe: i]) {
                case (let exp?, let typ?): marks.append(Mark(expected: exp, typed: typ, kind: .wrong))
                case (let exp?, nil): marks.append(Mark(expected: exp, typed: nil, kind: .missing))
                case (nil, let typ?): marks.append(Mark(expected: nil, typed: typ, kind: .extra))
                case (nil, nil): break
                }
            }
            if pe < expected.count {
                let same = key(expected[pe], keepCase: true) == key(given[pg], keepCase: true)
                marks.append(Mark(expected: expected[pe], typed: given[pg], kind: same ? .correct : .miscased))
            }
            e = pe + 1
            g = pg + 1
        }

        let right = marks.filter(\.counts).count
        return Result(marks: marks, score: expected.isEmpty ? 0 : Double(right) / Double(expected.count))
    }

    /// Words as written, minus tokens that are only punctuation.
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).map(String.init).filter { !key($0, keepCase: false).isEmpty }
    }

    /// The comparable form of a word: no punctuation, umlauts and ß spelled out.
    static func key(_ word: String, keepCase: Bool) -> String {
        var text = word.precomposedStringWithCanonicalMapping
        for (plain, umlaut) in [("a\"", "ä"), ("o\"", "ö"), ("u\"", "ü"), ("A\"", "Ä"), ("O\"", "Ö"), ("U\"", "Ü")] {
            text = text.replacingOccurrences(of: plain, with: umlaut)
        }
        text = String(
            text.unicodeScalars.filter { !CharacterSet.punctuationCharacters.contains($0) }.map(Character.init))
        if !keepCase { text = text.lowercased() }
        for (umlaut, spelled) in [
            ("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("Ä", "Ae"), ("Ö", "Oe"), ("Ü", "Ue"), ("ß", "ss"),
        ] {
            text = text.replacingOccurrences(of: umlaut, with: spelled)
        }
        return text
    }

    /// Index pairs of the longest common subsequence of two word lists.
    static func longestCommonRun(_ a: [String], _ b: [String]) -> [(Int, Int)] {
        guard !a.isEmpty, !b.isEmpty else { return [] }
        var table = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in stride(from: a.count - 1, through: 0, by: -1) {
            for j in stride(from: b.count - 1, through: 0, by: -1) {
                table[i][j] = a[i] == b[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1])
            }
        }
        var pairs: [(Int, Int)] = []
        var i = 0
        var j = 0
        while i < a.count, j < b.count {
            if a[i] == b[j] {
                pairs.append((i, j))
                i += 1
                j += 1
            } else if table[i + 1][j] >= table[i][j + 1] {
                i += 1
            } else {
                j += 1
            }
        }
        return pairs
    }
}

/// The listening speed ladder: 0.75× → 1× → native, one step up after three dictations in a row
/// at 90% or better at the current speed (docs/learning-plan.md §5).
public enum DictationSpeed: Double, CaseIterable, Sendable {
    case slow = 0.75
    case normal = 1.0
    case native = 1.15

    public struct Attempt: Sendable {
        public let speed: Double
        public let score: Double

        public init(speed: Double, score: Double) {
            self.speed = speed
            self.score = score
        }
    }

    public static let passScore = 0.9
    public static let runToMoveUp = 3

    /// The speed to dictate at now, replaying every attempt in order.
    public static func current(after attempts: [Attempt]) -> DictationSpeed {
        var level = DictationSpeed.slow
        var run = 0
        for attempt in attempts where attempt.speed == level.rawValue {
            run = attempt.score >= passScore ? run + 1 : 0
            if run >= runToMoveUp, let next = level.next {
                level = next
                run = 0
            }
        }
        return level
    }

    var next: DictationSpeed? {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self).map({ $0 + 1 }), all.indices.contains(index) else { return nil }
        return all[index]
    }

    /// Shown next to the replay key.
    public var label: String {
        switch self {
        case .slow: "0,75×"
        case .normal: "1×"
        case .native: "1,15×"
        }
    }
}

extension Array {
    fileprivate subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension Dictation {
    /// The sentence to dictate at the end of a sprint. Candidates are sentences captured from
    /// input (0027) and cards that have graduated to day reviews (so their word is known), minus
    /// anything already in the sprint. Never-dictated first, captured before cards, then the one
    /// dictated longest ago. Nil when there is nothing yet.
    public static func pick(
        deck: [StudyCard], states: [String: ReviewState], captured: [StudyCard] = [], excluding: Set<String>,
        lastDictated: [String: Date]
    ) -> StudyCard? {
        let graduated = deck.filter { states[$0.id]?.phase == .review }
        return (captured + graduated).enumerated()
            .filter { !excluding.contains($0.element.id) }
            .min { a, b in
                let da = lastDictated[a.element.id] ?? .distantPast
                let db = lastDictated[b.element.id] ?? .distantPast
                return da == db ? a.offset < b.offset : da < db
            }?.element
    }
}
