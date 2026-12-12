/// Help on a typed card when the word will not come (0058): each tap of Petunjuk shows a little
/// more, and the last step shows the answer. A word typed right after a hint was remembered, but
/// not cleanly, so it rates Hard; taking the whole answer rates Again.
public enum Hint {
    public enum Step: Sendable, Equatable {
        /// The answer box takes the article's colour (der blue, die red, das green).
        case articleColor(Article)
        /// The start of the answer, e.g. "der Z…" or "m…".
        case firstLetter(String)
        /// The whole answer; the card counts as forgotten.
        case answer(String)
    }

    /// The steps for a card. A produce card on a noun starts with the article's colour; a gap
    /// asks for the word alone (0052), so it has no colour step.
    public static func steps(for card: StudyCard, gap: Bool) -> [Step] {
        let start = card.word.prefix(1) + "…"
        guard !gap, let article = card.article else {
            return [.firstLetter(String(start)), .answer(card.word)]
        }
        return [.articleColor(article), .firstLetter("\(article.rawValue) \(start)"), .answer(card.spokenHeadword)]
    }

    /// The rating once `used` hints were taken. No hint leaves the checker's rating alone; any
    /// hint caps it at Hard, and reaching the answer step is Again.
    public static func rating(_ checked: Rating, used: Int, steps: Int) -> Rating {
        guard used > 0 else { return checked }
        if used >= steps { return .again }
        return checked == .good || checked == .easy ? .hard : checked
    }
}
