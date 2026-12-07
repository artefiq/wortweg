# 0028 · Minimal pairs: one ear-training item in the middle of each sprint

- **Status:** Accepted · 2026-12-08
- **Builds:** [0003](0003-session-shape-endless-run.md), [0005](0005-answer-modes.md)

## Context
German sounds that Indonesian does not separate (u/ü, o/ö, long/short vowels, ch/sch) change meaning: *schon* vs *schön*, *Mutter* vs *Mütter*. The session flow listed minimal pairs as a sprint item, but there were none.

## Decision
```mermaid
flowchart LR
    Build["Sprint builder"] --> Cards["11 cards"]
    Build --> Pair["1 pair slot<br/>at position 6"]
    Pair --> Play["Hear one word"] --> Tap["Tap one of two"]
    Tap -- "right" --> Next1["Benar · both meanings · 1.2 s"]
    Tap -- "wrong" --> Next2["Yang diputar: … · word replays · 1.6 s"]
```

- **Content:** 33 pairs in `MinimalPairs.all` (WortwegCore) across 10 contrasts: u/ü, o/ö, a/ä, long/short, ch/sch, ch/k, h/no h, z/s, ie/ei, -n/-m. Each pair has both words and both Indonesian meanings.
- **Place:** a sprint is **11 cards + 1 pair**, the pair in the middle, so it breaks up a run of typing instead of opening or closing it.
- **Choice:** contrasts take turns, the one drilled longest ago first. Inside a contrast, the pair heard longest ago. Which of the two words plays is random.
- **Mastery:** a contrast with **9 of its last 10** right drops out. When all are mastered, all come back.
- **Answer:** two big keys (`pair.0`, `pair.1`), one tap, no typing. The result shows which word played and both meanings. A wrong answer replays the word.
- **No requeue:** a missed pair does not come back in the same sprint (`Sprint.answer(knewIt:requeues: false)`). The contrast comes back in a later sprint.
- **Stored** as an `Attempt` (kind `pair`, score 1 or 0), **not** in FSRS.
- **Time** counts to the form strand ([0025](0025-strand-time.md)), like cards.

## Why
- Discrimination is a short, separate skill: a few hundred quick trials are enough, so a fixed rate (1 per sprint) and a mastery cut-off fit better than spaced review.
- Rotating contrasts stops one easy contrast from filling the history.
- Requeueing a pair right after showing the answer would test memory of the last 5 seconds, not hearing.
- One tap keeps it fast; typing would test spelling instead of hearing.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Pairs as FSRS cards | FSRS models forgetting a fact; hearing a contrast does not decay like that, and pairs would crowd the due queue |
| A separate pairs mode on Home | One more decision before practice; the plan wants pairs mixed in |
| Pair first or last in the sprint | First delays the cards that are due; last is taken by dictation ([0026](0026-dictation.md)) |
| Recorded human audio | Not available yet; TTS says both words clearly enough to start |
| Requeue on a miss | See Why |

## Not yet
- Pairs are not checked by a native speaker, like the deck ([0009](0009-bundled-a1-starter-deck.md)).
- No per-contrast progress screen. The data is there (`Attempt` rows).
- Debug flag `-pairFirst YES` puts the pair at index 0, for UI tests.
