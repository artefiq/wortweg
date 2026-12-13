# 0057 · Recognition cards ask for the meaning out of four

- **Status:** Accepted · 2026-12-13
- **Supersedes:** [0024](0024-swipe-to-answer.md)
- **Changes:** [0005](0005-answer-modes.md), [0023](0023-typed-answers.md), [0030](0030-fluency-flash.md), [0052](0052-review-variants.md)

## Context
The 10-minute check, the German-side day review and Kilat showed the German word and asked the learner to grade themself: Bisa or Lagi, by key or by swipe. The learner said the goal of Bisa / Lagi felt strange: nothing checked the answer, so it was unclear what the step was for, and the swipe needed its own rethink.

## Decision
- These cards show the German word (heard, with its article colour) and **four Indonesian meanings**. Tap one.
- **Right:** the key turns dark, the meaning and example appear, the card moves on after 700 ms (Kilat: 250 ms, no reveal).
- **Wrong:** the tapped meaning is struck through, the right one turns dark, the meaning and example appear; it moves on after 2.2 s, or at the next tap. The card comes back at the end of the sprint, as before.
- Graded by the app: right = Good, wrong = Again. Same FSRS effect as Bisa / Lagi had.
- **Distractors** (`MeaningChoice`, in WortwegCore): meanings of other cards, never one equal to the right meaning. Words already met come first, then the same theme, then the same kind (noun or not). The question is seeded by the card and its review count, so it does not reshuffle while it is up and differs next time.
- **Swipe is gone**, with `Swipe`, `SwipeCard` and their tests.
- Right taps cheer as `picked` (medium), Kilat stays `flicked` (light), per [0050](0050-right-answer-feedback.md).

## Why
- A check the app makes is honest: the learner finds out whether they knew it, instead of whether they felt they did.
- It stays fast, which is the point of the 10-minute check ([0023](0023-typed-answers.md)): typing is where the word is built, the next day.
- Choosing the **meaning** is still recognition. [0005](0005-answer-modes.md) rules out choosing **German** from options, and that rule stays.
- Distractors from words already met, in the same theme, cannot be ruled out by being unfamiliar, so the pick still needs the word.

## Weaker than typing, on purpose
Picking from four is weaker practice than recall. That is acceptable here because this step only catches a word that did not stick; the strong practice is typed (produce, gap, dictation).

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Keep Bisa / Lagi, make the question clearer | Still self-graded; the learner's doubt was about the goal, not the label |
| Type the German at the 10-minute check | Doubles the cost of each new word on day 1 ([0023](0023-typed-answers.md)) |
| Random distractors | Easy to win by elimination |
| Keep the swipe for right/wrong | Four options do not map onto two directions |

## Changed 2026-12-13: wait for Lanjut
Moving on by itself (700 ms after a right pick, 2.2 s after a wrong one) cut the voice off before it finished, and left too little time to read the example. Now, after the tap:
- Only the right option stays, plus the wrong pick if there was one, struck through.
- The card shows the meaning and the example sentence.
- A Lanjut key moves on.

Kilat keeps moving on by itself, because pace is its point (0030). It also keeps all four options where they were, the others dimmed, because at that speed options that vanish or move feel like a jump.

## Changed 2026-12-13: green and red
After a pick, the right option turns green (the flood green, `Palette.right`). A wrong pick turns red (`Palette.wrong`) and stays struck through, so it reads without colour too. This applies everywhere one option is picked: meaning choices on cards and in Kilat, and minimal pairs.

## Changed 2026-12-13: a fresh order every time
The order was seeded by the card and its review count only, so a card came back laid out exactly the same: after a miss, and after relaunching the app. The learner noticed and could have learned positions. The seed now also mixes in a per-launch salt and the card's place in the sprint. The order stays put while a card is up (the view freezes it on the tap), and is new each time the card comes round.
