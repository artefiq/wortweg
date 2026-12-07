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

/// Seconds per strand for one calendar day, keyed by `day` ("2026-12-07", local time).
/// CloudKit-ready: defaults everywhere, no unique constraint, so lookups take the first match
/// (docs/decisions/0025-strand-time.md).
@Model
final class StudyDay {
    var day: String = ""
    var formSeconds: Double = 0
    var inputSeconds: Double = 0
    var outputSeconds: Double = 0
    var fluencySeconds: Double = 0

    init(day: String) {
        self.day = day
    }

    var time: StrandTime {
        StrandTime([.form: formSeconds, .input: inputSeconds, .output: outputSeconds, .fluency: fluencySeconds])
    }

    func add(_ seconds: Double, to strand: Strand) {
        switch strand {
        case .form: formSeconds += seconds
        case .input: inputSeconds += seconds
        case .output: outputSeconds += seconds
        case .fluency: fluencySeconds += seconds
        }
    }

    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// One scored practice that is not a card review: a dictation (0026), a minimal pair (score 1
/// or 0, 0028), an output sentence (0029) or a fluency run (score = cards per minute, 0030).
/// CloudKit-ready.
@Model
final class Attempt {
    var kind: String = "dictation"
    var refID: String = ""
    var at: Date = Date.distantPast
    var speed: Double = 1
    var score: Double = 0

    enum Kind {
        static let dictation = "dictation"
        static let pair = "pair"
        static let output = "output"
        static let fluency = "fluency"
        /// One pass through a grammar point's drills; ref = point id, score = first-try share (0033).
        static let grammar = "grammar"
        /// One shadowed sentence; score = share of words heard right (0034).
        static let shadow = "shadow"
    }

    init(kind: String, refID: String, at: Date, speed: Double, score: Double) {
        self.kind = kind
        self.refID = refID
        self.at = at
        self.speed = speed
        self.score = score
    }
}

/// A sentence pasted or typed after watching input. Dictated from the next day on (0027).
/// CloudKit-ready.
@Model
final class CapturedSentence {
    var id: String = ""
    var text: String = ""
    var capturedAt: Date = Date.distantPast
    /// Where it came from, e.g. "Nicos Weg A1 · Folge 4–6".
    var source: String = ""

    init(text: String, capturedAt: Date, source: String) {
        self.id = "capture-" + UUID().uuidString
        self.text = text
        self.capturedAt = capturedAt
        self.source = source
    }
}

/// A mistake found by AI correction, kept as a card (0034). CloudKit-ready.
@Model
final class MistakeNote {
    var id: String = ""
    var wrong: String = ""
    var right: String = ""
    var explanation: String = ""
    var sentence: String = ""
    var createdAt: Date = Date.distantPast

    init(id: String, mistake: Correction.Mistake, sentence: String, createdAt: Date) {
        self.id = id
        wrong = mistake.wrong
        right = mistake.right
        explanation = mistake.explanation
        self.sentence = sentence
        self.createdAt = createdAt
    }

    var card: StudyCard {
        .mistake(id: id, Correction.Mistake(wrong: wrong, right: right, explanation: explanation), sentence: sentence)
    }
}
