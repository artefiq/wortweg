import Foundation
import SwiftData
import WortwegCore

/// Minimal pairs, output sentences and fluency runs (0028–0030).
extension ProgressStore {
    func recordPair(_ question: PairQuestion, correct: Bool, at now: Date = .now) {
        pairHistory.append(MinimalPairs.Attempt(pairID: question.pair.id, correct: correct, at: now))
        context.insert(
            Attempt(kind: Attempt.Kind.pair, refID: question.pair.id, at: now, speed: 1, score: correct ? 1 : 0))
        try? context.save()
    }

    /// The next output sprint: sentences from cards already met.
    func outputSprint() -> [StudyCard] {
        OutputPractice.pick(deck: deck, states: states, lastPracticed: lastOutput)
    }

    /// Saves one written sentence. Does not touch the card's schedule: writing a whole
    /// sentence is a different skill from recalling the word.
    func recordOutput(_ card: StudyCard, score: Double, at now: Date = .now) {
        lastOutput[card.id] = now
        context.insert(Attempt(kind: Attempt.Kind.output, refID: card.id, at: now, speed: 1, score: score))
        try? context.save()
    }

    /// The next fluency sprint, empty until five words are in day reviews.
    func fluencySprint() -> [StudyCard] {
        FluencyPractice.pick(deck: deck, states: states)
    }

    /// Saves a fluency run's pace. Returns true when it beats the best so far.
    @discardableResult
    func recordPace(_ pace: Double, at now: Date = .now) -> Bool {
        guard pace > 0 else { return false }
        let isBest = pace > bestPace
        bestPace = max(bestPace, pace)
        context.insert(Attempt(kind: Attempt.Kind.fluency, refID: "run", at: now, speed: 1, score: pace))
        try? context.save()
        return isBest
    }
}
