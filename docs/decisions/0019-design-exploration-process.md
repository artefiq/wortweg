# 0019 · How visual directions are explored

- **Status:** Accepted · 2026-12-07

## Context
Round 1 (styles A · Papier, B · Nacht, C · Bahn) was rejected. All three used the same dashboard layout with different colours, were static, and drew a fake keyboard. For an app whose identity is how it *feels*, static colour swaps are no choice at all.

## Decision
- Each exploration round offers **2–4 genuinely different directions**, each built on its own idea from the subject, with its own layout and its own motion.
- Directions are shown as **live, touchable prototypes** (`design/prototypes/`), not static pictures.
- Every round is judged against [design-principles.md](../design-principles.md).
- Option names stay stable across rounds (round 2: Stapel, Linie, Puls).
- Final feel is confirmed in SwiftUI on the iPhone before it is locked.

## Why
You can only judge motion and touch by using them. Distinct ideas give a real choice and can be mixed.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Colour variants of one layout (round 1) | No real choice; hides the lack of an idea |
| Static mockups only | Cannot show the app's main quality |
| Going straight to SwiftUI for every direction | Slower to iterate; HTML prototypes are enough to pick a direction |
