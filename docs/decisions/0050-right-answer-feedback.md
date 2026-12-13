# 0050 · Right answers you can feel, see and hear

- **Status:** Accepted · 2026-12-09
- **Changes:** [0015](0015-native-feel-rules.md) rule 6, the sound column of the haptics catalogue in [design-system](../design-system.md)

## Context
A right typed answer gave one small tick and the word "Benar". It did not feel like a win. The learner often studies with the iPhone on silent, so a sound that respects the switch would never be heard.

## Decision
The reward grows with the effort the answer took (`Cheer.right`):

| Effort | Where | Feedback |
|---|---|---|
| Typed or built | New and review cards, Kalimat, dictation, gap and order drills | Green glow over the screen that fades in 0.45 s, the answer pops (order drills: each word in turn), two rising taps, and a two-note wooden knock whose pitch climbs a semitone per combo step (up to 7) |
| Picked | Minimal pairs | One tap and one short wooden knock |
| Flicked | Bisa / Lagi: 10-minute checks and Kilat | One tap only, so fast runs stay fast |

- **Sounds are made in code** (`Sounds`): a struck wooden bar, a fundamental plus fast-dying overtones at about 4× and 9.2×, 2 ms attack, exponential decay. They match the physical keys ([0021](0021-tactile-key-buttons.md)); no audio files, no licences.
- **They play in silent mode**, on the same audio session as the German voice, which already did. **Suara efek** in Settings turns them off.
- **Latihan shows the combo** (×2 and up, in green) next to the progress count. Card runs and Kalimat already show it behind the card.
- Combo milestones keep their flood and burst; the knock plays with them for typed and picked answers.
- With Reduce Motion the pop is off; the glow stays.
- **The pop is a plain state animation** (`scaleEffect` plus `withAnimation`), never a `keyframeAnimator`. A keyframeAnimator around a focused TextField made the field invisible from the next question on: the gap drill lost its answer box after the first right answer, and the card answer bar was at risk too. Found on the iPhone 2026-12-09; the field stays now.
- **The gap drill uses the card answer field:** the same filled box and ä ö ü ß keys as `AnswerBar`. A bare underline with a faint placeholder read as no field at all.

## Why
- Effort earns reward: a typed sentence deserves more than a flick, and a big effect on every Kilat card would slow it down.
- Haptics and the glow work on silent; the sound is extra and can be switched off.
- A wooden knock fits an app built from physical keys; a beep would sound like a computer.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Sounds that respect the silent switch | The learner would rarely hear them |
| Three sound sets to choose from | The learner asked for one that fits the design |
| Mascot reaction | More to draw; the glow and pop say it already |
| A sound for wrong answers | Mistakes stay quiet: a soft thud is enough |

## Changed 2026-12-13: Kilat knocks, misses get a soft sound
The learner found Kilat silent: a right pick only vibrated, and a wrong one made no sound. "Flicked" was meant for Bisa / Lagi swipes, and those are gone ([0057](0057-meaning-choice.md)).
- **A right Kilat pick** now plays the same short knock as any other picked answer, without the glow.
- **A wrong answer** (cards, Kilat, drills) plays `miss`: two low, soft knocks stepping down (330 → 247 Hz), quieter than a right one.
- Both are switched off by **Suara efek**.

This replaces "A sound for wrong answers" in the table of dropped alternatives.
