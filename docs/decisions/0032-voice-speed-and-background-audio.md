# 0032 · One voice speed for all speech, and audio that keeps playing

- **Status:** Accepted · 2026-12-08
- **Builds:** [0026](0026-dictation.md)

## Context
Speed was only adjustable inside dictation (its ladder). Every other word and sentence played at one fixed speed. Speech also stopped when the screen locked.

## Decision
- **Pengaturan → Kecepatan suara:** a segmented control with the dictation speeds. Changing it plays "Guten Morgen" at the new speed.
- It sets `Speaker.baseSpeed`, used by **all speech except dictation**, which keeps its own ladder so its accuracy-per-speed numbers stay comparable.
- **Background audio:** `UIBackgroundModes: audio` in `Support/wortweg-Info.plist`, so speech already playing finishes when the screen locks.

## Why
- Beginners need slower audio everywhere, not only in dictation; later, faster than normal is useful practice.
- Dictation's ladder is a measurement; a global setting would change what it measures.
- An Info.plist file because `INFOPLIST_KEY_UIBackgroundModes` is not a supported generated key.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A speed button on every card | Clutter on the card; speed rarely changes |
| Applying the setting to dictation too | See Why |
| Free slider | Steps match the ladder and are easier to hit |
