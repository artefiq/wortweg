# 0020 · Visual direction: Puls · Fokus

- **Status:** Accepted · 2026-12-07 · Settles the open direction in [0014](0014-visual-style-and-spacing.md)

## Context
Round 2 offered Stapel, Linie, Puls and Puls · Fokus as live prototypes ([0019](0019-design-exploration-process.md)). Puls was liked for its energy; the open question was whether its loud colour helps or hurts learning (research summary in [design-principles.md](../design-principles.md#colour-and-learning)).

## Decision
Build **Puls · Fokus**:
- Giant, expanded, black-weight type; letters slam in; the combo number sits huge behind the word.
- **Calm ground** while you think: light by day, dark at night (follows the system).
- **Colour only where it means something:** the noun takes its article colour (der blue, die pink-red, das green); a full-screen colour flood fires only at combos **3, 5 and 10**, holds under a second, then returns to calm; the end-of-sprint beat celebrates in full colour.
- Answers in a run: tap to reveal, then **Bisa / Lagi**. Typed answers ([0005](0005-answer-modes.md)) come with the next card types and keep this look.
- Type is **SF Pro Expanded, Black** (system font with `.width(.expanded)`), not a bundled font.

## Why
- Keeps the energy that made Puls appealing.
- Removes colour from the thinking moment (seductive-details effect) and moves it to feedback and reward, where it reinforces instead of distracts.
- Article colour turns grammatical gender into a visual memory cue.
- SF Pro Expanded gives the same wide, heavy look as the prototype's Unbounded while staying native (Dynamic Type, no font licence, no bundle weight).

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Original Puls (colour on every answer, red ground) | Colour as decoration during thinking; tiring over 90 minutes |
| Stapel | Most tactile, but weaker sense of journey; its card gestures may return inside Puls later |
| Linie | Strong progress story; may return as the map tab |
| Bundled Unbounded font | Extra weight and licence notice for a look SF Pro Expanded already gives |
