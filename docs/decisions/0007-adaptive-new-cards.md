# 0007 · Adaptive number of new cards per day

- **Status:** Accepted · 2026-12-07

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
