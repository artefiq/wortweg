import Foundation
import WortwegCore

extension ProgressStore {
    /// Theme name per card id, for picking distractors from the same theme (0057).
    private static let themeOf: [String: String] = Dictionary(
        Deck.a1Themes.flatMap { theme, ids in ids.map { ($0, theme) } }, uniquingKeysWith: { first, _ in first })

    /// The four meanings for a recognition card. Seeded by the card and its review count, so the
    /// question stays put while the card is up and is shuffled anew next time.
    func meaningQuestion(for card: StudyCard) -> MeaningChoice.Question {
        let met = Set(states.filter { $0.value.phase != .new }.keys)
        return MeaningChoice.question(
            for: card, deck: deck, met: met, themeOf: Self.themeOf,
            seed: MeaningChoice.seed(card.id, turn: states[card.id]?.reps ?? 0))
    }
}
