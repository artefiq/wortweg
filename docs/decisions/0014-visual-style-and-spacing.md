# 0014 · Visual style and spacing scale

- **Status:** Accepted (direction pending; round 1 variants rejected, see [0019](0019-design-exploration-process.md)) · 2026-12-07

## Context
The app should feel juicy and bold without copying Duolingo.

## Decision
- Style: chosen from the round 2 directions (Stapel, Linie, Puls) in [design-principles.md](../design-principles.md). Round 1 ("German-flavoured bold" colour variants A · Papier, B · Nacht, C · Bahn) was rejected.
- **Spacing:** only **4 · 8 · 16 · 24 · 32 · 48 · 64** pt, via `Spacing` tokens. Any other literal spacing is a bug.
- System fonts (SF Pro Rounded or SF Pro, depending on the variant) so Dynamic Type works.

Details: [design-system.md](../design-system.md).

## Why
A fixed scale keeps every screen consistent and makes layout decisions fast. System fonts look native and cost nothing.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Duolingo-like bright cartoon | Copies another product's identity |
| Subtle Apple-native look | Not "juicy" enough for the motivation layer |
| Free-form spacing | Inconsistent screens, slow decisions |
| Custom bundled fonts | Weaker Dynamic Type support, extra licensing |
