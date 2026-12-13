import Foundation
import WortwegCore

extension ProgressStore {
    /// Theme name per card id, for picking distractors from the same theme (0057).
    private static let themeOf: [String: String] = Dictionary(
        Deck.a1Themes.flatMap { theme, ids in ids.map { ($0, theme) } }, uniquingKeysWith: { first, _ in first })

    /// Mixed into every question's seed, so the same card at the same step is laid out
    /// differently from one launch to the next (0057).
    private static let launchSalt = Int.random(in: 0..<1_000_000)

    /// The four meanings for a recognition card. `turn` is the card's place in the sprint: the
    /// question stays put while the card is up, and is shuffled anew each time it comes round,
    /// even within one sprint, so the right answer's position cannot be learned (0057).
    func meaningQuestion(for card: StudyCard, turn: Int) -> MeaningChoice.Question {
        let met = Set(states.filter { $0.value.phase != .new }.keys)
        let reps = states[card.id]?.reps ?? 0
        return MeaningChoice.question(
            for: card, deck: deck, met: met, themeOf: Self.themeOf,
            seed: MeaningChoice.seed(card.id, turn: Self.launchSalt &+ reps &* 1_000 &+ turn))
    }
}
