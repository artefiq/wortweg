# 0003 · A session is one endless run of short sprints

- **Status:** Accepted · 2026-12-07
- **Changed by:** [0054](0054-beat-waits-after-practice.md), [0059](0059-learning-limit.md) (new words wait for the words being learned; no pulling ahead)

## Context
"Fast" for this app means **fast progress**: the most real learning per minute, every day. It does not mean short sessions. Duolingo's lesson path adds padding and lets the app, not the review schedule, decide what you study.

## Decision
Pressing **LOS!** starts one continuous run made of **sprints** (~12 items or ~3 minutes):
1. due reviews first,
2. then new cards (rate from [0007](0007-adaptive-new-cards.md)),
3. plus 1–2 dictation sentences and a minimal pair (heavier in weeks 1–2).

Each sprint ends with a **2-second reward beat** (XP counting up, best combo, "+N words known", ring filling). The next sprint then starts by itself after a 3-second skip/stop window. You can stop after any sprint. *Changed by [0054](0054-beat-waits-after-practice.md): a touch stops the countdown, and Kilat and Kalimat do not continue by themselves.*

See the flow diagram in [session-flow.md](../session-flow.md).

## Why
- The mix follows what FSRS says is due, which is what actually builds memory.
- Sprints give the "one more round" pull without a "Continue" tap between every exercise.
- Stopping after any sprint makes a 10-minute day as valid as a 90-minute one, which protects the streak on busy days.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Duolingo-style lesson path | Padding; order decided by a path, not by memory science |
| Separate mode buttons (Cards / Dictation / Pairs) | Too much choosing; easy to skip the uncomfortable modes |
| Fixed-length lessons | Ending mid-flow wastes momentum |
