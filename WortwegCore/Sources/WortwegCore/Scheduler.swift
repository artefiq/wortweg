import Foundation

/// Where a card is in its life.
public enum ReviewPhase: String, Codable, Sendable {
    /// Never answered.
    case new
    /// Seen today for the first time; one more check before it earns a day interval.
    case learning
    /// Has a day-based interval.
    case review
    /// Was forgotten; one more check before it goes back to day intervals.
    case relearning
}

/// Everything the app remembers about one card between sessions.
public struct ReviewState: Codable, Sendable, Equatable {
    public var cardID: String
    public var phase: ReviewPhase
    public var memory: MemoryState?
    public var due: Date
    public var lastReview: Date?
    /// When the card was first answered; used to count today's new cards.
    public var firstSeen: Date?
    public var reps: Int
    public var lapses: Int

    public init(
        cardID: String, phase: ReviewPhase, memory: MemoryState?, due: Date, lastReview: Date?,
        firstSeen: Date?, reps: Int, lapses: Int
    ) {
        self.cardID = cardID
        self.phase = phase
        self.memory = memory
        self.due = due
        self.lastReview = lastReview
        self.firstSeen = firstSeen
        self.reps = reps
        self.lapses = lapses
    }

    public static func new(cardID: String) -> ReviewState {
        ReviewState(
            cardID: cardID, phase: .new, memory: nil, due: .distantPast, lastReview: nil, firstSeen: nil,
            reps: 0, lapses: 0)
    }
}

/// Turns one answer into the card's next state and due date, using FSRS for the memory maths
/// and one 10-minute step for new and forgotten cards (docs/decisions/0022-fsrs-5-scheduler.md).
public struct Scheduler: Sendable {
    public let fsrs: FSRS
    /// One short step so a word met for the first time is checked again in the same run.
    public let learningStep: TimeInterval
    public let maximumIntervalDays: Int

    public init(fsrs: FSRS = FSRS(), learningStep: TimeInterval = 600, maximumIntervalDays: Int = 36_500) {
        self.fsrs = fsrs
        self.learningStep = learningStep
        self.maximumIntervalDays = maximumIntervalDays
    }

    public func review(_ state: ReviewState, rating: Rating, at now: Date) -> ReviewState {
        var next = state
        let elapsed = state.lastReview.map { now.timeIntervalSince($0) / 86_400 } ?? 0
        let memory = fsrs.nextState(state.memory, elapsedDays: elapsed, rating: rating)
        next.memory = memory
        next.lastReview = now
        next.firstSeen = state.firstSeen ?? now
        next.reps += 1

        switch (state.phase, rating) {
        case (.new, .easy), (.learning, .good), (.learning, .easy), (.relearning, .good),
            (.relearning, .easy), (.review, .hard), (.review, .good), (.review, .easy):
            next.phase = .review
            next.due = now.addingTimeInterval(intervalDays(memory) * 86_400)
        case (.review, .again):
            next.phase = .relearning
            next.lapses += 1
            next.due = now.addingTimeInterval(learningStep)
        case (.new, _):
            next.phase = .learning
            next.due = now.addingTimeInterval(learningStep)
        case (.learning, _), (.relearning, _):
            next.due = now.addingTimeInterval(learningStep)
        }
        return next
    }

    /// Whole days, at least one, at most the cap. No fuzz yet: one learner, small deck.
    private func intervalDays(_ memory: MemoryState) -> Double {
        let days = fsrs.intervalDays(stability: memory.stability).rounded()
        return min(max(days, 1), Double(maximumIntervalDays))
    }
}
