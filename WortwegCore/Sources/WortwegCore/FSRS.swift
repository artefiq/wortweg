import Foundation

/// How well a card was remembered. Raw values are FSRS grades.
public enum Rating: Int, Codable, Sendable, CaseIterable {
    case again = 1, hard, good, easy
}

/// FSRS's two numbers for one card.
public struct MemoryState: Codable, Sendable, Equatable {
    /// Days until recall probability falls to 90%.
    public var stability: Double
    /// 1 (easy) ... 10 (hard): how fast stability grows.
    public var difficulty: Double

    public init(stability: Double, difficulty: Double) {
        self.stability = stability
        self.difficulty = difficulty
    }
}

/// The FSRS-5 memory model with its published default weights
/// (docs/decisions/0022-fsrs-5-scheduler.md). Pure maths: no dates, no storage.
public struct FSRS: Sendable {
    /// FSRS-5 defaults, fitted on ~20k Anki users. Replace with personal weights once there
    /// are enough reviews to optimise on.
    public static let defaultWeights: [Double] = [
        0.40255, 1.18385, 3.173, 15.69105, 7.1949, 0.5345, 1.4604, 0.0046, 1.54575, 0.1192,
        1.01925, 1.9395, 0.11, 0.29605, 2.2698, 0.2315, 2.9898, 0.51655, 0.6621,
    ]
    static let decay = -0.5
    static let factor = 19.0 / 81.0

    public let w: [Double]
    /// Recall probability the schedule aims for at each review.
    public let desiredRetention: Double

    public init(weights: [Double] = FSRS.defaultWeights, desiredRetention: Double = 0.9) {
        precondition(weights.count == 19, "FSRS-5 needs 19 weights")
        self.w = weights
        self.desiredRetention = desiredRetention
    }

    /// Probability of recalling a card `elapsedDays` after its last review.
    public func retrievability(elapsedDays: Double, stability: Double) -> Double {
        pow(1 + Self.factor * max(elapsedDays, 0) / stability, Self.decay)
    }

    /// Days until recall probability falls to `desiredRetention`.
    public func intervalDays(stability: Double) -> Double {
        stability / Self.factor * (pow(desiredRetention, 1 / Self.decay) - 1)
    }

    public func initialState(_ rating: Rating) -> MemoryState {
        MemoryState(stability: w[rating.rawValue - 1], difficulty: clamp(initialDifficulty(rating)))
    }

    /// Memory after answering with `rating`, `elapsedDays` after the previous review.
    public func nextState(_ state: MemoryState?, elapsedDays: Double, rating: Rating) -> MemoryState {
        guard let state else { return initialState(rating) }
        let difficulty = nextDifficulty(state.difficulty, rating: rating)
        let stability: Double
        if elapsedDays < 1 {
            stability = shortTermStability(state.stability, rating: rating)
        } else {
            let r = retrievability(elapsedDays: elapsedDays, stability: state.stability)
            stability =
                rating == .again
                ? forgetStability(state, retrievability: r)
                : recallStability(state, retrievability: r, rating: rating)
        }
        return MemoryState(stability: max(stability, 0.01), difficulty: difficulty)
    }

    private func initialDifficulty(_ rating: Rating) -> Double {
        w[4] - exp(w[5] * Double(rating.rawValue - 1)) + 1
    }

    /// Linear damping towards 10, then mean reversion towards the "easy" starting difficulty.
    private func nextDifficulty(_ d: Double, rating: Rating) -> Double {
        let delta = -w[6] * Double(rating.rawValue - 3)
        let damped = d + delta * (10 - d) / 9
        return clamp(w[7] * initialDifficulty(.easy) + (1 - w[7]) * damped)
    }

    private func recallStability(_ s: MemoryState, retrievability r: Double, rating: Rating) -> Double {
        let hardPenalty = rating == .hard ? w[15] : 1
        let easyBonus = rating == .easy ? w[16] : 1
        let growth =
            exp(w[8]) * (11 - s.difficulty) * pow(s.stability, -w[9]) * (exp(w[10] * (1 - r)) - 1)
        return s.stability * (growth * hardPenalty * easyBonus + 1)
    }

    private func forgetStability(_ s: MemoryState, retrievability r: Double) -> Double {
        let next =
            w[11] * pow(s.difficulty, -w[12]) * (pow(s.stability + 1, w[13]) - 1) * exp(w[14] * (1 - r))
        return min(next, s.stability)
    }

    private func shortTermStability(_ s: Double, rating: Rating) -> Double {
        s * exp(w[17] * (Double(rating.rawValue - 3) + w[18]))
    }

    private func clamp(_ d: Double) -> Double { min(max(d, 1), 10) }
}
