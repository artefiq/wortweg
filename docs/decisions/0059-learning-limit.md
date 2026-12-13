# 0059 · New words wait for the words being learned

- **Status:** Accepted · 2026-12-13
- **Supersedes:** [0007](0007-adaptive-new-cards.md)
- **Changes:** [0003](0003-session-shape-endless-run.md)

## Context
[0007](0007-adaptive-new-cards.md) gave 15 new cards a day (5 to 25 by accuracy). The learner said the words were not sticking, and asked why it should be per day at all: what if someone studies all day but keeps getting them wrong?

## Decision
- **No daily limit.** At most **8 words in their learning step** at once (`RunQueue.learningLimit`): words just met and waiting for their 10-minute check, and words forgotten and being relearned.
- A new word comes in only when one of those goes on to day reviews.
- Due reviews are never limited.
- **No pulling ahead.** A word waiting in its 10-minute step is not shown early, even when nothing else is left.
- When everything left is waiting, Home says **"Kurze Pause."** and "Kata lagi diendapkan · balik *N* menit lagi", LOS is off, and the other keys (unit, Kalimat, Kilat, Tonton) stay open. Home rebuilds once when the first word is due, so LOS comes back by itself; only the countdown line ticks (every 15 s), because redrawing all of Home on a timer once swallowed a tap on LOS.
- Gone with 0007: `NewCardRate`, the "+5 kata baru" key, "Kata baru dikurangi dulu…", and the `-homeState` debug flag. The widget counts 8 new words for a later day.

## Why
- The limit follows what is actually being learned. Getting words right lets new ones in all day; missing them stops new words until the current ones stick, which is exactly when more would hurt.
- The wait between seeing a word and checking it is what makes it stick; showing it early makes it feel known when it is not.
- 8 fits one sprint, so a sprint of new words is followed by its checks, not by more new words.

## Trade-off
On a day with many misses (or many lapses in relearning) new words come more slowly. That is the intent, but it can feel slow.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Keep 0007 with a lower base (8 a day) | Still per day: blocks a good long session and lets a bad one keep adding |
| Show waiting words early as extra practice | Practising too soon makes a word feel learned before it is |
| Open new words anyway when everything is waiting | That is the pile-up the limit exists to stop |
