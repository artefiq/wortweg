/// How practice turns into XP and when the screen celebrates.
///
/// Rewards only real practice (see docs/design-principles.md, "Honest rewards").
public enum Reward {
    /// Combos that trigger a full-screen colour flood. Kept rare so each one feels earned.
    public static let floodMilestones: Set<Int> = [3, 5, 10]

    /// XP for a correct answer: 10, plus 2 per combo step up to a bonus of 10.
    public static func xpForCorrect(combo: Int) -> Int {
        10 + min(max(combo, 0), 5) * 2
    }

    /// XP for an honest "not yet": small, so admitting a miss never feels punished.
    public static let xpForAgain = 2

    public static func isFloodMilestone(_ combo: Int) -> Bool {
        floodMilestones.contains(combo)
    }
}
