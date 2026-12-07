import Foundation
import SwiftData
import WortwegCore

/// Stored review state for one card. CloudKit-ready: every property has a default and there are
/// no unique constraints (docs/decisions/0012-local-swiftdata-cloudkit-ready.md).
@Model
final class CardProgress {
    var cardID: String = ""
    var phase: String = ReviewPhase.new.rawValue
    var hasMemory: Bool = false
    var stability: Double = 0
    var difficulty: Double = 0
    var due: Date = Date.distantPast
    var lastReview: Date?
    var firstSeen: Date?
    var reps: Int = 0
    var lapses: Int = 0

    init(cardID: String) {
        self.cardID = cardID
    }

    var state: ReviewState {
        ReviewState(
            cardID: cardID,
            phase: ReviewPhase(rawValue: phase) ?? .new,
            memory: hasMemory ? MemoryState(stability: stability, difficulty: difficulty) : nil,
            due: due, lastReview: lastReview, firstSeen: firstSeen, reps: reps, lapses: lapses)
    }

    func apply(_ state: ReviewState) {
        phase = state.phase.rawValue
        hasMemory = state.memory != nil
        stability = state.memory?.stability ?? 0
        difficulty = state.memory?.difficulty ?? 0
        due = state.due
        lastReview = state.lastReview
        firstSeen = state.firstSeen
        reps = state.reps
        lapses = state.lapses
    }
}

/// Every answer ever given. Kept so FSRS weights can later be fitted to this learner
/// and so accuracy can drive the adaptive new-card rate (0007).
@Model
final class ReviewLog {
    var cardID: String = ""
    var rating: Int = 0
    var reviewedAt: Date = Date.distantPast
    var elapsedDays: Double = 0
    var phaseBefore: String = ""

    init(cardID: String, rating: Rating, reviewedAt: Date, elapsedDays: Double, phaseBefore: ReviewPhase) {
        self.cardID = cardID
        self.rating = rating.rawValue
        self.reviewedAt = reviewedAt
        self.elapsedDays = elapsedDays
        self.phaseBefore = phaseBefore.rawValue
    }
}
