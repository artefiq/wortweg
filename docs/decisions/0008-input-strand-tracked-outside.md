# 0008 · Input strand happens outside the app, but is tracked inside it

- **Status:** Accepted · 2026-12-07 · Built as [0027](0027-input-timer.md): the timer counts time away, and sentences become dictations (vocab cards from them are not built yet)

## Context
25 minutes a day go to meaning-focused input (Nicos Weg, Easy German). The app cannot legally host those videos.

## Decision
The app shows today's assignment (e.g. *Nicos Weg A1, ep. 4–6*), opens YouTube/DW, and runs a timer that fills the **Input** ring. On return it asks for **3–5 sentences** from the episode (paste or type); they become cards and tomorrow's dictation.

## Why
- The app stays the hub for the whole 90 minutes, so the rings are honest.
- The plan's "sentences from the episode → cards → dictation → shadowing" loop becomes one flow.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Host or embed videos | Licensing |
| Track input manually elsewhere | Rings become meaningless; the sentence capture gets skipped |
| Only in-app TTS dialogues | Not enough real, natural input |
