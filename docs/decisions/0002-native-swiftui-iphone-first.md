# 0002 · Native SwiftUI app, iPhone first, iOS 27

- **Status:** Accepted · 2026-12-07

## Context
The app must feel like a real app: gestures that follow the finger, custom haptics, instant feedback. Most of the 90 daily minutes happen on the phone (cards in short bursts, listening with AirPods, speaking into the mic).

## Decision
- Native **SwiftUI**, no web views.
- **iPhone only** for now (`TARGETED_DEVICE_FAMILY = 1`, portrait only). iPad and visionOS removed from the template; the Mac target returns in week 8 from the same code.
- Minimum **iOS 27.0**.

## Why
- Core Haptics, spring physics, gesture-driven animation and on-device speech are only fully available natively.
- iOS 27 is the lowest version that has everything the roadmap needs:

| Feature | Needs |
|---|---|
| SwiftData | iOS 17 |
| SpeechAnalyzer (shadowing), on-device Foundation Models | iOS 26 |
| Foundation Models with other providers, Evaluations framework | iOS 27 |

- The app is for personal use (see [0016](0016-personal-use-scope.md)) on an iPhone 17, so a lower target would only add `#available` checks with no user to benefit.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Web app / PWA, React Native, Flutter | Gestures and haptics feel "web-like"; no first-class access to Apple's speech and AI frameworks |
| iOS 26 minimum | Would need availability checks around multi-provider AI; nobody gains from it |
| iPad and Mac from day 1 | Triples layout work before the core loop is proven |
