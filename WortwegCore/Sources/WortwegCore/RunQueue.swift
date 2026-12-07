import Foundation

/// Decides what the next sprint contains (docs/decisions/0003-session-shape-endless-run.md):
/// due reviews first, most overdue first, then new cards in deck order up to today's limit.
/// Cards still in their 10-minute step are pulled ahead only when nothing else is left.
public struct RunQueue: Sendable {
    public let due: [StudyCard]
    public let fresh: [StudyCard]
    public let learningAhead: [StudyCard]
    public let newLeftToday: Int

    public init(
        deck: [StudyCard], states: [String: ReviewState], now: Date, newPerDay: Int,
        calendar: Calendar = .current
    ) {
        let startOfDay = calendar.startOfDay(for: now)
        let seenToday = states.values.filter { ($0.firstSeen ?? .distantPast) >= startOfDay }.count
        newLeftToday = max(newPerDay - seenToday, 0)

        let started = deck.compactMap { card in states[card.id].map { (card, $0) } }
            .filter { $0.1.phase != .new }
            .sorted { $0.1.due < $1.1.due }
        due = started.filter { $0.1.due <= now }.map(\.0)
        learningAhead =
            started
            .filter { $0.1.due > now && ($0.1.phase == .learning || $0.1.phase == .relearning) }
            .map(\.0)
        fresh = Array(
            deck.filter { states[$0.id] == nil || states[$0.id]?.phase == .new }.prefix(newLeftToday))
    }

    /// Cards waiting right now, shown as the big number on Home.
    public var waitingCount: Int { due.count + fresh.count }

    /// Up to `size` cards for the next sprint.
    public func next(_ size: Int) -> [StudyCard] {
        let now = Array((due + fresh).prefix(size))
        return now.isEmpty ? Array(learningAhead.prefix(size)) : now
    }
}
