# 0007 · Adaptive number of new cards per day

- **Status:** Superseded by [0059](0059-learning-limit.md) · 2026-12-13 (accepted 2026-12-07)

## Context
Every new card costs roughly ten reviews over the following month. Too many new cards leads to a review pile-up, the most common reason people quit Anki. Too few slows progress.

## Decision
- Start at **15** new cards per day.
- Raise toward **25** while review accuracy is **≥ 90%** and the review backlog is **< 20 minutes**.
- Drop to **5** when behind (backlog over the limit or accuracy below 80%).
- When doing well, offer **"+5 lagi"** at the end of a run.

The rule lives in `WortwegCore` and is unit-tested.

## Why
The fastest pace that does not collapse after three weeks. It uses data the app already has (FSRS accuracy and due counts).

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Fixed 15/day | Leaves speed on the table on good weeks |
| Unlimited, user's choice | Pile-up after an enthusiastic first week |

## As built (2026-12-07)
`NewCardRate` in `WortwegCore` (8 unit tests), read by `ProgressStore` from the `ReviewLog`.

```mermaid
flowchart TD
    A[Day reviews, last 7 days] --> B{At least 20?}
    B -- no --> C{Backlog over 20 min?}
    C -- yes --> F[5 new]
    C -- no --> D[15 new]
    B -- yes --> E{Accuracy under 80% or backlog over 20 min?}
    E -- yes --> F
    E -- no --> G[Ramp: 80% → 5 · 85% → 15 · 90%+ → 25, steps of 5]
```

| Choice | Why chosen | What was dropped, and why |
|---|---|---|
| **Accuracy = day reviews not answered Lagi**, last 7 days | Day reviews are the real test of memory. Typed Hard (a typo) still counts as remembered | Counting 10-minute checks too: those are almost always right, so they would inflate accuracy and hide forgetting |
| **At least 20 day reviews** before accuracy counts | With 3 reviews one miss swings accuracy by 33 points | A fixed "one week" wait: 20 reviews can arrive sooner or later than that depending on use |
| **Linear ramp between 80% and 90%**, rounded to steps of 5 | FSRS aims for 90% retention, so real accuracy sits near 90%. A hard switch at 90% would flip 15 ↔ 25 every day; the ramp moves gently and the steps of 5 stop the Home number twitching | The original three tiers (5 / 15 / 25); a stored day-to-day step (+5 per good day), which needs state that can drift and is hard to test |
| **Backlog = due cards × 8 s**, limit 20 min (150 cards) | 8 s is about one recognise or typed card. The due count is known at once; no timing data is stored yet | Measuring real seconds per card: the review log has no durations yet. Can replace the constant later |
| **Recomputed every time**, no stored rate | Nothing to migrate or get out of sync; the same inputs always give the same number | Saving today's rate at midnight |
| **"+5 kata baru"** on Home, only when today's cards are done, accuracy ≥ 90% and the backlog is fine | Lets a good day go further without raising the default. Only offered when ahead, so it cannot dig a hole | Offering it on the end-of-sprint screen: Home is where "done for today" is shown. An always-on "more" button: that is the pile-up this decision exists to prevent |
| "+5" is **kept in memory for today only** | Resets by itself tomorrow; a relaunch just means the extra cards already seen count against today's limit | Saving it in SwiftData: a whole model for one number that lives for a day |
| Home says **"Kata baru dikurangi dulu sampai ulangan beres"** when slowed down | The number of new cards changes without the learner asking, so the app says why | A silent change, which feels like a bug |

Debug builds take `-homeState ahead|behind` to show both Home states without a week of reviews.
