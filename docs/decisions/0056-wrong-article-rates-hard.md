# 0056 · A wrong article on a right noun rates Hard

- **Status:** Accepted · 2026-12-13
- **Changes:** [0005](0005-answer-modes.md), [0023](0023-typed-answers.md)

## Context
[0023](0023-typed-answers.md) rated `die Zug` for *der Zug* as Again, the same as not knowing the word at all. The learner said most wrong answers were a blank or a wrong article, and that the app felt like failing every session.

## Decision
- A right noun with a wrong or missing article is `.almost(.article)`: **Hard**, not Again (`AnswerChecker.check`).
- The feedback reads "Hampir · artikelnya der Zug"; the card above shows the word with its article in the article colour.
- A hard answer waits for Return like every flagged one, so the article can be read.
- Endings stay strict: `mache` for *machen* is still Again.

## Why
- The word was remembered; only the article was not. Again resets the word's memory and sends it back to relearning, which punishes the part that was right.
- Hard still shortens the next interval, so the word, and its article, comes back sooner.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Keep Again (0005) | Too harsh for a learner who is losing motivation; makes every noun twice as hard as a verb |
| Count the article as fully right | Then nothing trains it; articles are what Indonesian speakers most often get wrong |
| Track the article as a separate card | A second schedule per noun; more state for one learner |
