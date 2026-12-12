# 0030 · Fluency: fast runs of words you already know

- **Status:** Accepted · 2026-12-08
- **Builds:** [0006](0006-no-countdown-timers.md), [0024](0024-swipe-to-answer.md), [0025](0025-strand-time.md)
- **Changed by:** [0057](0057-meaning-choice.md) (pick the meaning out of four instead of Bisa / Lagi)

## Context
The fluency bar (20 min a day) had nothing to fill it. Fluency work in the plan is easy material, done fast: it trains speed of access, not new knowledge.

## Decision
- **Key on Home:** **Kilat** (`home.fluency`). Faded with "Perlu 5 kata hafal" until 5 cards are in day reviews.
- **Sprint:** up to 20 cards in the *review* phase, highest FSRS stability first (`FluencyPractice.pick`).
- **Item:** recognise (Indonesian ↔ German), Bisa / Lagi or swipe. **Bisa moves on after 250 ms without revealing.** A tap during that pause moves on at once. Lagi shows the answer.
- **No countdown** on screen ([0006](0006-no-countdown-timers.md)). The beat afterwards shows the pace: **"17,2 kartu/menit"**, plus **"Rekor baru"** when it beats the best.
- **Not in FSRS:** these are not reviews; they would push intervals out for words that were not due. Stored as an `Attempt` (kind `fluency`, score = pace). *Changed by [0047](0047-fluency-lapses-and-output-words.md): Lagi on a known word is logged as Again.*
- **Time** counts to the fluency strand, at most 20 s per card.

## Why
- Easiest first: fluency practice only works when nearly every answer is right.
- Showing the pace afterwards rewards speed without the stress of a clock during.
- Skipping the reveal on Bisa is what makes it fast; reading the answer you already knew is wasted time.
- Five words minimum: with fewer, the run loops the same few cards and becomes memorising the order.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A timer per card or a countdown | Against [0006](0006-no-countdown-timers.md) |
| Typing in fluency runs | Typing speed would set the pace, not recall |
| Logging fluency answers to FSRS | See Decision |
| Graded readers for fluency reading | No content yet; later |
| Disabling the button during the pause | Fast tappers lost taps |

## Not yet
- Fluency reading (easy texts read quickly).
- Pace history beyond the best.
