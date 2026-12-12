import Foundation

/// Decides what the next sprint contains (docs/decisions/0003-session-shape-endless-run.md):
/// due reviews first, most overdue first, then new cards in deck order.
///
/// New cards are limited by how many words are still being learned, not by the day (0059): at
/// most `learningLimit` words may sit in their 10-minute step at once (new and just met, or
/// forgotten and relearned). A new word comes in only when one of those has gone on to day
/// reviews, so a learner who keeps missing meets no new words until the current ones stick, and
/// one who keeps getting them right can go on all day. Words waiting in their step are not
/// pulled ahead: the wait is what makes them stick.
public struct RunQueue: Sendable {
    public static let learningLimit = 8

    public let due: [StudyCard]
    public let fresh: [StudyCard]
    /// Words in their learning or relearning step, due or not.
    public let learningCount: Int
    /// When the next word still waiting in its step comes due, if any.
    public let nextLearningDue: Date?

    public init(
        deck: [StudyCard], states: [String: ReviewState], now: Date, learningLimit: Int = Self.learningLimit
    ) {
        let started = deck.compactMap { card in states[card.id].map { (card, $0) } }
            .filter { $0.1.phase != .new }
            .sorted { $0.1.due < $1.1.due }
        due = started.filter { $0.1.due <= now }.map(\.0)
        let learning = started.filter { $0.1.phase == .learning || $0.1.phase == .relearning }
        learningCount = learning.count
        nextLearningDue = learning.map(\.1.due).filter { $0 > now }.min()
        fresh = Array(
            deck.filter { states[$0.id] == nil || states[$0.id]?.phase == .new }
                .prefix(max(learningLimit - learning.count, 0)))
    }

    /// Cards waiting right now, shown as the big number on Home.
    public var waitingCount: Int { due.count + fresh.count }

    /// Nothing to do now, but words are settling in their step and come back at `nextLearningDue`.
    public var isSettling: Bool { waitingCount == 0 && nextLearningDue != nil }

    /// Up to `size` cards for the next sprint.
    public func next(_ size: Int) -> [StudyCard] {
        Array((due + fresh).prefix(size))
    }
}
