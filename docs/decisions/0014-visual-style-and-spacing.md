# 0014 · Visual style and spacing scale

- **Status:** Accepted (colour variant pending) · 2026-12-07

## Context
The app should feel juicy and bold without copying Duolingo.

## Decision
- Style family: **"German-flavoured bold"**: chunky press-down buttons, strong type, black/red/gold accents. Three variants are mocked up (A · Papier, B · Nacht, C · Bahn); the chosen one is recorded here.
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
