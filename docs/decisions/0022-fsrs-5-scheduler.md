# 0022 · FSRS-5 scheduling with one 10-minute step

- **Status:** Accepted · 2026-12-07

## Context
The run must show each card at the moment it is about to be forgotten ([0003](0003-session-shape-endless-run.md)). That needs a memory model, a rule for brand-new words, and stored state that survives app restarts.

## Decision
**Memory model:** FSRS-5, implemented in `WortwegCore/FSRS.swift` with the 19 published default weights and 90% desired retention.
- Each card has *stability* (days until recall falls to 90%) and *difficulty* (1–10).
- At 90% retention the next interval equals the stability.
- Reviews less than a day apart use FSRS-5's short-term formula, so seeing a word twice in one run is counted correctly instead of as a full review.
- Tests check the formulas against a worked example by hand (first Good → 3.17 days; Good on time → 11.13 days).

**Scheduler** (`Scheduler.swift`) on top of FSRS:

```mermaid
stateDiagram-v2
    [*] --> new
    new --> learning: Lagi / Bisa (back in 10 min)
    new --> review: Easy (later, with typed answers)
    learning --> learning: Lagi (10 min)
    learning --> review: Bisa (whole days, ≥ 1)
    review --> review: Bisa (FSRS interval)
    review --> relearning: Lagi (lapse, 10 min)
    relearning --> review: Bisa
    relearning --> relearning: Lagi
```

- Two buttons map to two ratings: **Lagi = Again**, **Bisa = Good**. Hard and Easy arrive with typed answers ([0005](0005-answer-modes.md)), where speed and typos can grade them honestly.
- A card answered Lagi also comes back **once at the end of the same sprint** (`Sprint`), so a word met for the first time is retried while it is fresh.
- **Queue** (`RunQueue`): due cards (most overdue first), then new cards in deck order up to **15 per day**. Cards still in their 10-minute step are pulled ahead only when nothing else is left. Sprints hold 12 cards.
- **Storage:** `CardProgress` (current state) and `ReviewLog` (every answer) in SwiftData, CloudKit-ready per [0012](0012-local-swiftdata-cloudkit-ready.md). UI tests launch with `-uiTesting` for an in-memory store.

## Why
- FSRS needs about 20–30% fewer reviews than Anki's SM-2 for the same retention (open-spaced-repetition benchmark), which means more new words per minute. That is the definition of "fast" in [0003](0003-session-shape-endless-run.md).
- The defaults are fitted on many users and work well from day 1. `ReviewLog` keeps everything needed to fit personal weights later.
- One 10-minute step instead of none: FSRS alone would send a just-met word away for 3 days. For a true beginner that first gap is too long, and the retry inside the run costs a few seconds.

## Not done yet (on purpose)
| Item | Why later |
|---|---|
| Adaptive 5–25 new cards ([0007](0007-adaptive-new-cards.md)) | Needs about a week of `ReviewLog` accuracy to steer by; fixed at 15 until then |
| Interval fuzz | It spreads due dates across many cards; with one learner and 300 cards, clumping is not a problem yet |
| Personal weight optimisation | Needs about 1,000 reviews |

## Alternatives dropped
| Option | Why dropped |
|---|---|
| SM-2 (classic Anki) | More reviews for the same retention; no memory model to reason with |
| FSRS without learning steps | A new word comes back only after 3 days, too long for a true beginner |
| Anki-style 1 min + 10 min steps | The end-of-sprint retry already does the 1-minute job |
| Four rating buttons now | Self-grading Hard vs Good is unreliable and slows every card |
