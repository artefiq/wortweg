import Foundation

/// Nation's four strands, the shape of the 90-minute day (docs/learning-plan.md §4,
/// docs/decisions/0025-strand-time.md).
public enum Strand: String, CaseIterable, Sendable {
    /// Language-focused learning: cards, dictation, grammar.
    case form
    /// Meaning-focused input: watching and listening outside the app (0008).
    case input
    /// Meaning-focused output: speaking and writing about real things.
    case output
    /// Fluency: known material, faster.
    case fluency

    public var targetMinutes: Int {
        switch self {
        case .form, .input: 25
        case .output, .fluency: 20
        }
    }
}

/// Seconds spent on each strand in one day.
public struct StrandTime: Sendable, Equatable {
    /// Longest a single card can count. Past this the learner has most likely put the phone down.
    public static let cardCap: TimeInterval = 60
    /// A dictation is a whole sentence, often replayed, so it may count for longer.
    public static let dictationCap: TimeInterval = 120

    private var store: [Strand: TimeInterval]

    public init(_ seconds: [Strand: TimeInterval] = [:]) {
        store = seconds.mapValues { max($0, 0) }
    }

    public func seconds(_ strand: Strand) -> TimeInterval { store[strand] ?? 0 }

    /// Whole minutes, rounded down.
    public func minutes(_ strand: Strand) -> Int { Int(seconds(strand) / 60) }

    /// How full the strand's bar is, 0…1.
    public func fraction(_ strand: Strand) -> Double {
        min(seconds(strand) / Double(strand.targetMinutes * 60), 1)
    }

    public mutating func add(seconds: TimeInterval, to strand: Strand) {
        guard seconds > 0 else { return }
        store[strand, default: 0] += seconds
    }

    /// Time a card counts for: from when it appeared to when it was answered, at most `cap`.
    public static func cardSeconds(shownAt: Date, answeredAt: Date, cap: TimeInterval = cardCap) -> TimeInterval {
        min(max(answeredAt.timeIntervalSince(shownAt), 0), cap)
    }
}
