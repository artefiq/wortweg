import Foundation

/// Output practice (docs/decisions/0029-output-sentences.md): read a sentence in Indonesian,
/// write it in German, see it marked word by word against the card's sentence.
public enum OutputPractice {
    public static let sprintSize = 8
    /// Longest one sentence can count toward the output bar.
    public static let sentenceCap: TimeInterval = 120

    /// Sentences whose word has been met at least once and is not being relearned (a forgotten
    /// word goes back to the cards first, 0047), never-practised first, then the one practised
    /// longest ago; deck order breaks ties. Captured sentences have no Indonesian, so they are
    /// left out.
    public static func pick(
        deck: [StudyCard], states: [String: ReviewState], lastPracticed: [String: Date], count: Int = sprintSize
    ) -> [StudyCard] {
        let met = deck.enumerated().filter { entry in
            let card = entry.element
            guard let phase = states[card.id]?.phase else { return false }
            return phase != .new && phase != .relearning && !card.isCaptured && !card.sentenceID.isEmpty
        }
        return
            met
            .sorted { a, b in
                let da = lastPracticed[a.element.id] ?? .distantPast
                let db = lastPracticed[b.element.id] ?? .distantPast
                return da == db ? a.offset < b.offset : da < db
            }
            .prefix(count)
            .map(\.element)
    }
}

/// Fluency practice (docs/decisions/0030-fluency-flash.md): words already in day reviews,
/// easiest first, answered as fast as the learner comfortably can. No countdown (0006):
/// the pace is measured and shown afterwards, never pushed during.
public enum FluencyPractice {
    public static let sprintSize = 20
    /// Fewer known words than this and the practice is not offered: it would loop the same few.
    public static let minimumWords = 5
    /// Longest one card can count toward the fluency bar.
    public static let cardCap: TimeInterval = 20

    /// Day-review cards with the most stable memory first: fluency work uses easy material.
    public static func pick(deck: [StudyCard], states: [String: ReviewState], count: Int = sprintSize)
        -> [StudyCard]
    {
        let known = deck.enumerated().compactMap { entry -> (StudyCard, Double, Int)? in
            guard let state = states[entry.element.id], state.phase == .review else { return nil }
            return (entry.element, state.memory?.stability ?? 0, entry.offset)
        }
        guard known.count >= minimumWords else { return [] }
        return
            known
            .sorted { $0.1 == $1.1 ? $0.2 < $1.2 : $0.1 > $1.1 }
            .prefix(count)
            .map(\.0)
    }

    /// What a fluency answer does to the card's schedule (0047). A right pick changes nothing, so known
    /// words are not pushed further out; a wrong pick on a word in day reviews means it was forgotten,
    /// so it goes back to relearning. A word already being relearned is left alone.
    public static func rating(knewIt: Bool, phase: ReviewPhase?) -> Rating? {
        !knewIt && phase == .review ? .again : nil
    }

    /// Cards per minute, one decimal. Zero when no time passed.
    public static func pace(cards: Int, seconds: TimeInterval) -> Double {
        guard seconds > 0 else { return 0 }
        return (Double(cards) / (seconds / 60) * 10).rounded() / 10
    }
}
