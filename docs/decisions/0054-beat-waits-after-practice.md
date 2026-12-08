# 0054 · The beat waits after a practice run

- **Status:** Accepted · 2026-12-09
- **Changes:** [0003](0003-session-shape-endless-run.md)

## Context
After every sprint, the reward beat started the next sprint by itself after 3.6 seconds ([0003](0003-session-shape-endless-run.md)). After Kilat or Kalimat, the learner read the pace, reached for **Berhenti**, and the timer won: their tap landed on a fresh practice run instead of Home.

## Decision
- **Card queue (LOS):** the beat still moves on by itself, but the **first touch anywhere on the beat** stops the countdown and hides its bar. Lanjut and Berhenti then wait for a tap.
- **Kilat and Kalimat:** no countdown. The beat waits for **Lanjut** or **Berhenti**. These runs are chosen one at a time from Home, so a second round should be a choice.
- An auto-continue that fires after the beat has gone (Berhenti already pressed) does nothing.

## Why
- The endless run is the point of the card queue; a practice run is a single, deliberate visit.
- A countdown that cancels on touch keeps the flow for those who just watch and lets anyone who is reading stay.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A longer countdown | Moves the race, does not end it |
| No countdown anywhere | Loses the endless-run flow of the card queue |

## Lessons
A first fix that only stopped the countdown on touch still lost the race in the simulator; see [lessons](../lessons.md). Touch-to-stop on the card-queue beat is covered by UI tests since 2026-12-09: `testCardBeatMovesOnByItself` (untouched, the next sprint starts) and `testTouchStopsCardBeatCountdown` (one touch, the beat stays past 6 s and Berhenti goes Home).
