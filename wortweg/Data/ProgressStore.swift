import Foundation
import SwiftData
import WortwegCore

/// The app's one source of review state: loads it from SwiftData, schedules answers with FSRS
/// and builds the next sprint.
@MainActor
@Observable
final class ProgressStore {
    /// Cards per sprint (docs/decisions/0003-session-shape-endless-run.md).
    static let sprintSize = 12

    let deck: [StudyCard]
    /// Fixed for now; the adaptive 5–25 rule (0007) needs a week of review logs first.
    var newPerDay = 15

    private(set) var states: [String: ReviewState] = [:]
    private var records: [String: CardProgress] = [:]
    private let context: ModelContext
    private let scheduler = Scheduler()

    init(context: ModelContext, deck: [StudyCard] = Deck.a1) {
        self.context = context
        self.deck = deck
        let stored = (try? context.fetch(FetchDescriptor<CardProgress>())) ?? []
        for record in stored where records[record.cardID] == nil {
            records[record.cardID] = record
            states[record.cardID] = record.state
        }
    }

    func queue(at now: Date = .now) -> RunQueue {
        RunQueue(deck: deck, states: states, now: now, newPerDay: newPerDay)
    }

    func nextSprint(at now: Date = .now) -> [StudyCard] {
        queue(at: now).next(Self.sprintSize)
    }

    func record(_ card: StudyCard, rating: Rating, at now: Date = .now) {
        let before = states[card.id] ?? .new(cardID: card.id)
        let after = scheduler.review(before, rating: rating, at: now)
        let record =
            records[card.id]
            ?? {
                let fresh = CardProgress(cardID: card.id)
                context.insert(fresh)
                records[card.id] = fresh
                return fresh
            }()
        record.apply(after)
        states[card.id] = after
        let elapsed = before.lastReview.map { now.timeIntervalSince($0) / 86_400 } ?? 0
        context.insert(
            ReviewLog(cardID: card.id, rating: rating, reviewedAt: now, elapsedDays: elapsed, phaseBefore: before.phase)
        )
        try? context.save()
    }

    static func container(inMemory: Bool) -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: CardProgress.self, ReviewLog.self, configurations: config)
        } catch {
            fatalError("Could not open the progress store: \(error)")
        }
    }
}
