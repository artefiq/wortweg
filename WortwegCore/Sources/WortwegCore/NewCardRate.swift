import Foundation

/// How many new cards today (docs/decisions/0007-adaptive-new-cards.md).
///
/// Steered by two numbers the app already has: how often day reviews were remembered over the
/// last week, and how many minutes of reviews are already due. Recomputed from scratch each
/// time, so there is no stored state to drift.
public struct NewCardRate: Sendable, Equatable {
    /// One past answer, as the review log records it.
    public struct Answer: Sendable {
        public let at: Date
        public let phaseBefore: ReviewPhase
        public let rating: Rating

        public init(at: Date, phaseBefore: ReviewPhase, rating: Rating) {
            self.at = at
            self.phaseBefore = phaseBefore
            self.rating = rating
        }
    }

    public static let base = 15
    public static let floor = 5
    public static let ceiling = 25
    /// Accuracy at or above which the rate is at its ceiling.
    public static let aheadAccuracy = 0.90
    /// Accuracy below which the rate is at its floor.
    public static let behindAccuracy = 0.80
    /// Fewer day reviews than this in the window and accuracy is not trusted yet.
    public static let minimumReviews = 20
    public static let window: TimeInterval = 7 * 86_400
    /// Rough time one review takes, used to turn the due count into minutes.
    public static let secondsPerReview = 8.0
    public static let backlogLimitMinutes = 20.0

    /// Share of day reviews not answered Again, or nil while there are too few to judge by.
    public let accuracy: Double?
    /// Minutes of reviews already due.
    public let backlogMinutes: Double

    public init(answers: [Answer], dueReviews: Int, now: Date) {
        let start = now.addingTimeInterval(-Self.window)
        let dayReviews = answers.filter { $0.phaseBefore == .review && $0.at >= start && $0.at <= now }
        accuracy =
            dayReviews.count < Self.minimumReviews
            ? nil
            : Double(dayReviews.filter { $0.rating != .again }.count) / Double(dayReviews.count)
        backlogMinutes = Double(dueReviews) * Self.secondsPerReview / 60
    }

    /// Too much already due, or too much being forgotten: slow down.
    public var isBehind: Bool {
        backlogMinutes > Self.backlogLimitMinutes || (accuracy.map { $0 < Self.behindAccuracy } ?? false)
    }

    /// Doing well enough to offer more new cards once today's are done.
    public var canAddMore: Bool {
        !isBehind && (accuracy.map { $0 >= Self.aheadAccuracy } ?? false)
    }

    /// New cards allowed today: 5 when behind, 15 without evidence, otherwise a ramp from 5 at
    /// 80% to 25 at 90%, in steps of 5 so the number on Home does not twitch day to day.
    public var perDay: Int {
        if isBehind { return Self.floor }
        guard let accuracy else { return Self.base }
        let span = Self.aheadAccuracy - Self.behindAccuracy
        let share = min(max((accuracy - Self.behindAccuracy) / span, 0), 1)
        let raw = Double(Self.floor) + share * Double(Self.ceiling - Self.floor)
        return Int((raw / 5).rounded()) * 5
    }
}
