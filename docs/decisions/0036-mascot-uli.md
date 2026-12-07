# 0036 · Mascot: Üli

- **Status:** Accepted · 2026-12-08
- **Supersedes:** [0018](0018-mascot-deferred.md)

## Context
0018 deferred the mascot until the learning loop worked. It does now.

## Decision
**Üli** is a bold **ü** drawn in code (`Mascot.swift`, SwiftUI Canvas): the letter's two dots are its eyes, the bowl its body. Moods: **idle** (blinks), **happy**, **proud** (hops), **sleepy** (nothing to do). It appears beside "Karten warten." on Home, on the reward beat, on the recap and next to the writing feedback. It never talks over learning and never guilt-trips.

## Why
- The umlaut is the most German thing on the keyboard and the first thing an Indonesian learner trips over.
- Drawn in code: no image assets, matches the type-driven Puls · Fokus look ([0020](0020-direction-puls-fokus.md)), animates cheaply, works in dark mode.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| An animal character | Off the type-only visual direction; needs an illustrator |
| A sad mascot when you skip a day | Guilt is not the motivation this app wants |
