# 0026 · Dictation: one sentence at the end of each sprint

- **Status:** Accepted · 2026-12-07

## Context
The plan asks for accurate listening ([learning plan §5](../learning-plan.md)): listen, type, see which words were wrong, with accuracy tracked per speed and a speed ladder of 0.75× → 1× → native. Until now the only listening was a single word on new cards.

## Decision
- **When:** each sprint gets **one dictation at the end**, once at least one card has graduated to day reviews.
- **What:** the example sentence of a graduated card that is not already in the sprint. Never-dictated sentences come first, then the one dictated longest ago.
- **How:**
  1. The sentence plays at the ladder speed and can be replayed.
  2. You type it, and Return checks it.
  3. Each word is marked: right, wrong capital, wrong (with what you typed), missing or extra.
- **Scoring:** the score is the share of the sentence's words you got right.
  - **100%** with nothing extra: each word locks in with its own tick (design-system haptics), and the next card comes by itself.
  - **90% or more** counts as known for the sprint's combo.
  - **Under 90%**: you wait for Return, and the sentence comes back once at the end of the sprint.
- **Speed ladder:** start at **0.75×**. Move up one step (1×, then 1.15×) after **three dictations in a row at ≥ 90%** at the current speed. It never moves down.
- **No effect on the card's schedule.** Results are saved as `Attempt` rows (kind `dictation`, speed, score), not in the review log.
- **Time:** dictation time counts toward the **form** strand, capped at 120 s per sentence instead of 60 s ([0025](0025-strand-time.md)).

```mermaid
flowchart LR
    S[Sprint cards] --> D{Any card graduated?}
    D -- no --> E[Sprint ends]
    D -- yes --> P[Pick its sentence] --> L[Play at ladder speed] --> T[Type] --> M[Mark word by word]
    M -->|100%| A[Lock-in ticks, move on]
    M -->|90–99%| W1[Wait for Return]
    M -->|< 90%| W2[Wait for Return, comes back once]
```

## What counts as right
| Typed | Counts? | Why |
|---|---|---|
| Missing or extra punctuation, extra spaces | yes, silently | Hearing does not tell you where a comma goes |
| `ae oe ue ss` or `a"` for ä ö ü ß | yes, silently | Keyboard noise, same rule as typed answers ([0023](0023-typed-answers.md)) |
| Wrong capital letter (`brot`) | yes, but marked | German capitalises nouns. Worth seeing, not worth failing a listening task over |
| One letter off (`Wonung`) | **no** | Dictation trains the exact form. A typo checker would hide exactly the mishearings (`Boot`/`Brot`) the exercise is for |
| An extra word | does not lower the score, but blocks "perfect" | You heard something that was not there. Worth seeing, but every word of the sentence was still caught |

## Why
- Sentences from graduated cards hold only words you already know, so the task is pure listening, not vocabulary (comprehensible input, §2 of the plan).
- One per sprint is a sentence about every three minutes. That is steady practice that never takes over the run.
- Keeping it out of FSRS keeps the schedule about *recalling the word*. Hearing it in a sentence is a different skill, measured on its own ladder.
- Mistakes are shown in ink, not red: right words fade and wrong ones stay dark and underlined. Colour is kept for milestones ([0020](0020-direction-puls-fokus.md)).

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A separate dictation session from Home | One more decision before learning; the run is meant to be one button ([0003](0003-session-shape-endless-run.md)) |
| Dictation on new cards | Their sentences hold the word being learned, so it would test vocabulary, not hearing |
| Grading the card in FSRS from the dictation | Mixes two skills; a misheard *other* word would push the card back |
| Typo tolerance as in typed answers | Hides the mishearings dictation exists to catch |
| A character-level diff | Noisy for learners; the plan asks for marked words |
| Moving down the ladder after misses | Speed changes in both directions feel random. A miss already resets the run of three |
| A "three sessions" rule (days) for the ladder | Needs a definition of a session. Three dictations in a row is close and easy to reason about |
| Red/green marking | Against the calm-ink rule |

Debug builds take `-forceMode dictate` to dictate every card.
