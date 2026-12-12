/// Recognition cards ask for the meaning out of four, checked by the app instead of graded by the
/// learner (0057). Distractors are meanings of words already met, from the same theme and of the
/// same kind (noun or not) where possible, so the choice cannot be won by ruling out strangers.
///
/// Picking German from options stays ruled out (0005): only the Indonesian meaning is chosen.
public enum MeaningChoice {
    public static let optionCount = 4

    /// One question: the meanings in the order shown, and which one is right.
    public struct Question: Sendable, Equatable {
        public let options: [String]
        public let answer: Int

        public init(options: [String], answer: Int) {
            self.options = options
            self.answer = answer
        }

        public func isCorrect(_ index: Int) -> Bool { index == answer }
    }

    /// Builds the question for `card`. `met` holds the ids of words the learner has already seen,
    /// `themeOf` maps a card id to its theme. The same seed always gives the same question, so a
    /// view can rebuild it on every redraw.
    public static func question(
        for card: StudyCard, deck: [StudyCard], met: Set<String>, themeOf: [String: String], seed: UInt64
    ) -> Question {
        var random = SeededGenerator(seed: seed)
        let own = key(card.gloss)
        let theme = themeOf[card.id]
        let isNoun = card.article != nil

        var seen: Set<String> = [own]
        let candidates = deck.filter { other in
            guard other.id != card.id, !other.gloss.isEmpty, !other.isCaptured, !other.isPairSlot else { return false }
            return seen.insert(key(other.gloss)).inserted
        }
        // Higher is a closer distractor: already met counts most, then theme, then kind.
        func score(_ other: StudyCard) -> Int {
            (met.contains(other.id) ? 4 : 0) + (theme != nil && themeOf[other.id] == theme ? 2 : 0)
                + ((other.article != nil) == isNoun ? 1 : 0)
        }
        let ranked = Dictionary(grouping: candidates, by: score)
            .sorted { $0.key > $1.key }
            .flatMap { $0.value.shuffled(using: &random) }
        var options = ranked.prefix(optionCount - 1).map(\.gloss) + [card.gloss]
        options.shuffle(using: &random)
        return Question(options: options, answer: options.firstIndex(of: card.gloss) ?? 0)
    }

    /// A stable seed from a card id and a turn, so a question does not reshuffle while it is up
    /// but differs the next time the card comes round. FNV-1a, not `hashValue`, which changes per launch.
    public static func seed(_ id: String, turn: Int) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in "\(id)#\(turn)".utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100_0000_01b3
        }
        return hash
    }

    private static func key(_ gloss: String) -> String {
        gloss.lowercased().trimmingCharacters(in: .whitespaces)
    }
}

/// SplitMix64: small, fast and the same on every run for the same seed.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9e37_79b9_7f4a_7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
        z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
        return z ^ (z >> 31)
    }
}
