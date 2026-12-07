# 0025 · Strand time: how the four bars on Home fill

- **Status:** Accepted · 2026-12-07 · Output ([0029](0029-output-sentences.md)) and fluency ([0030](0030-fluency-flash.md)) now fill their bars

## Context
Home shows four thin bars for the four strands of the 90-minute day ([learning plan §4](../learning-plan.md)): form 25 min, input 25, output 20, fluency 20. They were drawn but always empty. Only the form strand (cards) exists in the app so far; input ([0008](0008-input-strand-tracked-outside.md)), output and fluency come later.

## Decision
- `Strand` and `StrandTime` in `WortwegCore` (5 unit tests) hold the targets and turn seconds into a fill of 0…1.
- A new SwiftData model, `StudyDay`, stores **seconds per strand per local calendar day** ("2026-12-07").
- Each answered card adds **the time from when it appeared to when it was answered, capped at 60 s**, to the form strand.
- The bars keep their widths in proportion to the planned minutes. **Tap them** to show the names and minutes (*Bentuk 4/25 mnt*); tap again to hide. VoiceOver reads all four at once.
- Input, output and fluency stay at 0 until their activities exist. Their bars are wired and need only a call to `addStudy(_:to:)`.

```mermaid
flowchart LR
    Card[Card appears] -->|answered| T["seconds, max 60"]
    T --> D[(StudyDay · today)]
    D --> H[Home bars]
```

## Why
- Only active time counts. A card left on screen while you make coffee counts for at most a minute, so a full bar means real work.
- One row per day makes a weekly recap ("time per strand") a simple query later.
- Labels on tap keep Home quiet (one job: start learning, [0004](0004-home-screen.md)) and still explain the bars when you want to know.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Wall-clock time from LOS to the end of a sprint | Counts pauses, the beat screen and time spent away |
| Deriving time from gaps between `ReviewLog` entries | Works for cards only; input, output and fluency have no review log, so a separate store is needed anyway |
| Storing whole minutes (as first sketched in [architecture](../architecture.md)) | Cards take seconds; rounding each to minutes would lose most of the time |
| Concentric rings (the original idea in [0004](0004-home-screen.md)) | The Puls · Fokus direction ([0020](0020-direction-puls-fokus.md)) already replaced them with flat bars; rings would fight the giant number |
| Always-visible labels | Four extra lines of text on a screen whose one job is LOS |
| A 30 s cap per card | Produce cards with a long sentence can honestly take 40 s |
| Filling input by hand ("I watched 20 min") right now | Belongs with the input flow in 0008 (timer and sentence capture), not as a stopgap |
