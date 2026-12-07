import Foundation
import SwiftData
import WortwegCore

/// Free writing with AI correction and shadowing (0034).
extension ProgressStore {
    /// Saves each mistake as a card and the writing as an output attempt. Returns the new cards.
    @discardableResult
    func recordCorrection(_ correction: Correction, unit: ThemeUnit, at now: Date = .now) -> [StudyCard] {
        let sentences = SentenceCapture.split(correction.corrected)
        let notes = correction.mistakes.enumerated().map { index, mistake in
            let sentence =
                sentences.first { $0.lowercased().contains(mistake.right.lowercased()) } ?? correction.corrected
            return MistakeNote(
                id: "mistake-\(Int(now.timeIntervalSince1970))-\(index)", mistake: mistake, sentence: sentence,
                createdAt: now)
        }
        notes.forEach(context.insert)
        context.insert(
            Attempt(kind: Attempt.Kind.output, refID: "write-\(unit.id)", at: now, speed: 1, score: correction.score))
        try? context.save()
        let cards = notes.map(\.card)
        addMistakeCards(cards)
        return cards
    }

    func recordShadow(_ line: String, score: Double, at now: Date = .now) {
        context.insert(Attempt(kind: Attempt.Kind.shadow, refID: line, at: now, speed: 1, score: score))
        try? context.save()
    }
}
