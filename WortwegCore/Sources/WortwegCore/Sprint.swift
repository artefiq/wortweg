/// One sprint of a run: a short, fixed list of cards answered in order.
///
/// Pure value type so the run's rules are testable without any UI.
public struct Sprint: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        /// Knew it. `floods` is true when this combo is a celebration milestone.
        case correct(combo: Int, xpGained: Int, floods: Bool)
        /// Did not know it yet. Combo resets.
        case again(xpGained: Int)
    }

    public let cards: [StudyCard]
    public private(set) var index = 0
    public private(set) var combo = 0
    public private(set) var bestCombo = 0
    public private(set) var xp = 0
    public private(set) var correctCount = 0

    public init(cards: [StudyCard]) {
        self.cards = cards
    }

    public var current: StudyCard? {
        cards.indices.contains(index) ? cards[index] : nil
    }

    public var isFinished: Bool { index >= cards.count }

    /// 1-based position for display, capped at the sprint length.
    public var position: Int { min(index + 1, cards.count) }

    @discardableResult
    public mutating func answer(knewIt: Bool) -> Outcome? {
        guard !isFinished else { return nil }
        index += 1
        guard knewIt else {
            combo = 0
            xp += Reward.xpForAgain
            return .again(xpGained: Reward.xpForAgain)
        }
        combo += 1
        bestCombo = max(bestCombo, combo)
        correctCount += 1
        let gained = Reward.xpForCorrect(combo: combo)
        xp += gained
        return .correct(combo: combo, xpGained: gained, floods: Reward.isFloodMilestone(combo))
    }
}
