/// When a dragged recognition card counts as answered (docs/decisions/0024-swipe-to-answer.md).
public enum Swipe {
    public enum Direction: Sendable, Equatable {
        case left, right

        /// Right = Bisa (Good), left = Lagi (Again).
        public var rating: Rating { self == .right ? .good : .again }
    }

    /// Distance at which a drag commits; also where the detent tick fires.
    public static let threshold = 96.0
    /// Where a flick would land (SwiftUI's predicted end); far enough means a fast throw.
    public static let flickThreshold = 220.0

    /// The answer a drag ends in, or nil to spring back. The drag and the throw must agree.
    public static func decide(translation: Double, predictedEnd: Double) -> Direction? {
        let committed = abs(translation) >= threshold || abs(predictedEnd) >= flickThreshold
        guard committed, translation != 0, (translation > 0) == (predictedEnd > 0),
            abs(predictedEnd) >= threshold
        else { return nil }
        return translation > 0 ? .right : .left
    }

    /// -1 ... 1: how far towards a decision, for tilt and label fade.
    public static func progress(translation: Double) -> Double {
        max(-1, min(1, translation / threshold))
    }
}
