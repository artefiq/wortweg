# 0024 · Swipe to answer recognition cards

- **Status:** Superseded by [0057](0057-meaning-choice.md) · 2026-12-13 (accepted 2026-12-07)
- **Builds on:** [0005](0005-answer-modes.md) (recognition reviews are swiped), [0015](0015-native-feel-rules.md) rule 1 (everything follows the finger), [0023](0023-typed-answers.md) (which cards are recognition cards)

## Decision
On a recognition card (the 10-minute check), the card itself is the answer control:

| Part | Behaviour | Why |
|---|---|---|
| Follow | The card moves with your finger 1:1 up to 96 pt, then with 60% resistance | Direct manipulation; the resistance says "you're past the point" without a label |
| Tilt | Rotates around its bottom edge, 1° per 24 pt | Feels like a card held in the hand, not a panel sliding |
| Stamp | "Bisa" (dark key) on the left as you drag right, "Lagi" on the right as you drag left. It fades in with distance and pops slightly at the threshold | You always know what letting go will do |
| Detent | A rigid tick when crossing 96 pt, a soft one when crossing back | The decision point is felt, not looked for |
| Commit | Release past 96 pt, **or** a fast flick whose predicted end is past 220 pt. Drag and throw must point the same way | A flick is the fastest gesture on a phone; a throw back against the drag cancels |
| Bisa | The card flies off to the right; the next one comes after 220 ms | No waiting on a card you already knew |
| Lagi before reveal | The card springs back, opens to show the meaning, shakes, then moves on after 1.1 s | The point of a miss is to see the answer |
| Lagi after reveal | Flies off to the left | You have already seen it |
| Spring back | Short of the threshold, it returns with a bouncy spring | Nothing happens by accident |

- **The Bisa / Lagi keys stay** under the card. They are the target for VoiceOver and Switch Control, and they make the gesture discoverable. The hint line now reads "Ketuk untuk arti · geser untuk jawab".
- With Reduce Motion on, the card does not tilt.
- The commit rule lives in `WortwegCore/Swipe.swift` with unit tests; the view only feeds it the drag.

## Not done yet (on purpose)
| Item | Why later |
|---|---|
| Up = Easy, down = Hard (as in 0005) | Typed answers now give Hard honestly ([0023](0023-typed-answers.md)), and vertical drags fight scrolling and Control Center. Revisit if two directions feel too coarse |

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Remove the buttons, swipe only | Hurts accessibility and discoverability |
| Commit as soon as the threshold is crossed, without lifting | Accidental answers; you can't change your mind mid-swipe |
| Lagi always flies off | You would never see the answer you missed |
