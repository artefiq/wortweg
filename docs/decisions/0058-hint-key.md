# 0058 · Petunjuk: a hint key on typed reviews

- **Status:** Accepted · 2026-12-13
- **Changes:** [0023](0023-typed-answers.md)

## Context
On a day review the learner sees the Indonesian and must type the German. When the word would not come, the only way on was to type anything and be marked wrong. The learner said blanks were one of the two most common mistakes.

## Decision
A **lightbulb key** sits at the end of the ä ö ü ß row on produce and gap cards. Each tap shows a little more (`Hint`, in WortwegCore):

| Card | Tap 1 | Tap 2 | Tap 3 |
|---|---|---|---|
| Noun, produce | The answer box takes the article's colour | "der Z…" under the meaning | The answer |
| Other word, or gap | "m…" | The answer | — |

- Typed right after a hint: **Hard**, feedback "Benar · pakai petunjuk", waits for Return.
- The last step shows the answer as a wrong answer: **Again**, waits for Return, the card comes back at the end of the sprint.
- No hint: grading is unchanged.
- Not on new cards (the word is shown), dictation or Kalimat.

## Why
- A small cue that brings the word back is retrieval, not copying; a blank that ends in "Jawabannya …" teaches less.
- Hard says "remembered, not cleanly": the word comes back sooner without being reset.
- The colour step trains the article link (der blue, die red, das green) the app uses everywhere.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A "Tidak tahu" key that shows the answer | Same as the last step, without the steps that might have brought the word back |
| Hints that do not change the rating | Then a hint is free and every answer would use one |
| Showing the letter count as blanks | Gives away word length on every card; weaker cue than the first letter |
