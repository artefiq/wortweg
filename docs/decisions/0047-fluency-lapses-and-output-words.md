# 0047 · A fluency Lagi counts as forgotten; output skips forgotten words

- **Status:** Accepted · 2026-12-09
- **Changes:** [0029](0029-output-sentences.md), [0030](0030-fluency-flash.md)

## Context
Kilat kept every answer out of FSRS. Pressing Lagi on a word you thought you knew changed nothing: the word stayed in day reviews, came back in the next Kilat run, and could be asked in Tulis, where you had to write a whole sentence with a word you had just forgotten.

## Decision
- **Kilat Lagi** on a card in the *review* phase is logged as **Again**: the card goes to relearning (10 minutes), its lapse count rises, and it comes back in the next card run (`FluencyPractice.rating`).
- **Kilat Bisa** still does not touch the schedule, so known words are not pushed further out.
- A Lagi on a card already relearning (a second miss in the same run) changes nothing more.
- **Tulis** leaves out cards in the *relearning* phase. Once the card is recalled in a card run it is back in review and returns to Tulis.
- Kilat already serves only review-phase cards, so a forgotten word leaves Kilat too until it is recalled.

## Why
- Kilat is the cheapest place to notice a word has slipped; ignoring that signal wasted it.
- Writing a sentence needs the word first. Fix the word in the card run, then use it.
- Bisa stays out of FSRS for the reason 0030 gives: easy, early re-exposure is not a spaced review.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Log every Kilat answer to FSRS | Bisa would push intervals out for words that were not due |
| Only flag the word, without rescheduling | Nothing would bring it back sooner |
| Also leave out *learning* cards in Tulis | Not asked for; new words met today still get used in sentences |
