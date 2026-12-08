# 0015 · Native-feel rules for every screen

- **Status:** Accepted · 2026-12-07

## Context
The app must never feel like a web page wrapped in an app.

## Decision
Every screen follows these rules; breaking one is a bug:
1. **Everything follows the finger.** Cards drag, tilt slightly and spring back; the decision happens mid-swipe. Sheets dismiss interactively; swipe-back works everywhere.
2. **Custom Core Haptics** for correct (crisp tick), wrong (one soft thud), combo (ramps up), swipe threshold (detent tick) and session done (celebration). See the haptics catalogue in [design-system.md](../design-system.md).
3. **The keyboard stays up** between typing cards. Return submits; Return again advances. An **ä ö ü ß** row sits above the keyboard.
4. **No spinners.** Audio for the next three cards is rendered ahead; all data is local.
5. **Buttons are physical keys** that travel down on press, not on release, with a click on touch-down and a softer one on release. Details: [0021](0021-tactile-key-buttons.md). Spring animations at 120 Hz.
6. **Portrait only.** German audio always plays on headphones. Sound effects play in silent mode and can be turned off ([0050](0050-right-answer-feedback.md)).

## Why
These details are what make an app feel alive and fast, and they reinforce the learning loop instead of decorating it.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Default `UIImpactFeedbackGenerator` taps only | Every event feels the same |
| Tap-to-continue buttons | An extra tap per card adds up to minutes a day |
