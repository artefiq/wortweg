import Foundation

/// A theme unit (docs/decisions/0033-theme-units-and-grammar.md): a short dialogue, the theme's
/// words from the deck, and one grammar point with drills, explained in Indonesian.
public struct ThemeUnit: Codable, Identifiable, Sendable, Equatable {
    public struct Line: Codable, Sendable, Equatable {
        public let de: String
        /// The Indonesian meaning. Named after the language code in the content file.
        public let id: String
    }

    public let id: String
    public let level: String
    /// German theme name, e.g. "Einkaufen".
    public let theme: String
    /// Indonesian title, e.g. "Belanja".
    public let title: String
    public let dialogue: [Line]
    /// A free-writing task in Indonesian, corrected by the on-device model (0034).
    public let writing: String
    public let grammar: GrammarPoint
}

public struct GrammarPoint: Codable, Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    /// Paragraphs in Indonesian.
    public let explanation: [String]
    /// Rows of a small table; the first row is the header.
    public let table: [[String]]
    public let examples: [ThemeUnit.Line]
    public let drills: [Drill]
}

/// One grammar exercise.
public struct Drill: Codable, Identifiable, Sendable, Equatable, Hashable {
    public enum Kind: String, Codable, Sendable {
        /// Type the missing word(s) into `sentence` at "___".
        case gap
        /// Put the tiles of the first answer in order.
        case order
    }

    public let id: String
    public let kind: Kind
    /// The Indonesian meaning, plus the base form in brackets when the drill needs it.
    public let prompt: String
    /// For gap drills: the sentence with "___" where the answer goes.
    public let sentence: String?
    /// Accepted answers. For order drills the first one supplies the tiles.
    public let answers: [String]

    public init(id: String, kind: Kind, prompt: String, sentence: String? = nil, answers: [String]) {
        self.id = id
        self.kind = kind
        self.prompt = prompt
        self.sentence = sentence
        self.answers = answers
    }

    /// The finished sentence, for showing and speaking after an answer.
    public var solution: String {
        switch kind {
        case .gap: (sentence ?? "___").replacingOccurrences(of: "___", with: answers.first ?? "")
        case .order: answers.first ?? ""
        }
    }

    /// The words of the first answer without its closing punctuation, in a stable shuffled order:
    /// never the answer itself, so there is always something to do.
    public var tiles: [String] {
        let words = Self.words(answers.first ?? "")
        guard words.count > 1 else { return words }
        var random = SeededRandom(
            state: UInt64(truncatingIfNeeded: id.unicodeScalars.reduce(5381) { ($0 << 5) &+ $0 &+ Int($1.value) }))
        var shuffled = words
        repeat {
            shuffled = words.shuffled(using: &random)
        } while shuffled == words
        return shuffled
    }

    /// Closing punctuation of the first answer ("." "?" "!"), added back after the tiles.
    public var closing: String {
        guard let last = answers.first?.last, ".?!".contains(last) else { return "" }
        return String(last)
    }

    /// Right or wrong. Gap answers ignore case, extra spaces and ae/oe/ue/ss for umlauts and ß;
    /// order answers compare the tile sequence, ignoring case and closing punctuation.
    public func check(_ answer: String) -> Bool {
        switch kind {
        case .gap:
            let typed = Self.fold(answer)
            return !typed.isEmpty && answers.contains { Self.fold($0) == typed }
        case .order:
            let typed = Self.words(answer).map { $0.lowercased() }
            return answers.contains { Self.words($0).map { $0.lowercased() } == typed }
        }
    }

    static func words(_ sentence: String) -> [String] {
        sentence.trimmingCharacters(in: CharacterSet(charactersIn: ".?! "))
            .split(separator: " ").map(String.init)
    }

    static func fold(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "ä", with: "ae").replacingOccurrences(of: "ö", with: "oe")
            .replacingOccurrences(of: "ü", with: "ue").replacingOccurrences(of: "ß", with: "ss")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: ".?!"))
    }
}

/// A small deterministic generator so tile order is the same every time a drill is shown.
struct SeededRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

public enum Units {
    /// Share of a grammar point's drills right on the first try that counts as mastered.
    public static let masteredAt = 0.8

    public static let a1: [ThemeUnit] = {
        guard let url = Bundle.module.url(forResource: "a1", withExtension: "json", subdirectory: "units"),
            let data = try? Data(contentsOf: url),
            let units = try? JSONDecoder().decode([ThemeUnit].self, from: data)
        else { preconditionFailure("Bundled A1 units are unreadable") }
        return units
    }()

    /// How far a unit's words are: met at least once, and in day reviews ("hafal").
    public struct WordProgress: Sendable, Equatable {
        public let total: Int
        public let met: Int
        public let known: Int
        public var fraction: Double { total == 0 ? 0 : Double(known) / Double(total) }
    }

    public static func words(cardIDs: [String], states: [String: ReviewState]) -> WordProgress {
        let phases = cardIDs.compactMap { states[$0]?.phase }
        return WordProgress(
            total: cardIDs.count, met: phases.filter { $0 != .new }.count, known: phases.filter { $0 == .review }.count)
    }
}

/// One pass through a grammar point's drills. A missed drill comes back once at the end;
/// the score counts first tries only.
public struct DrillRun: Sendable, Equatable {
    public private(set) var queue: [Drill]
    public private(set) var index = 0
    public private(set) var firstTryRight = 0
    private let count: Int
    private var missed: Set<String> = []

    public init(drills: [Drill]) {
        queue = drills
        count = drills.count
    }

    public var current: Drill? { queue.indices.contains(index) ? queue[index] : nil }
    public var isFinished: Bool { current == nil }
    public var score: Double { count == 0 ? 0 : Double(firstTryRight) / Double(count) }
    public var progress: (done: Int, total: Int) { (index, queue.count) }

    /// Records the answer to the current drill and moves on.
    public mutating func answer(right: Bool) {
        guard let drill = current else { return }
        let isFirstTry = !missed.contains(drill.id)
        if right {
            if isFirstTry { firstTryRight += 1 }
        } else if isFirstTry {
            missed.insert(drill.id)
            queue.append(drill)
        }
        index += 1
    }
}
