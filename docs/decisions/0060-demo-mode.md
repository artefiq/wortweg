# 0060 · Demo mode

## Context
The learner wants to show the app to a friend. Their own deck is mid-learning (often "Kurze Pause."), and letting someone else answer would change their real schedule.

## Decision
A "Mode demo" toggle in Settings. When it is on:
- The app runs on a separate in-memory deck with its own settings suite.
- 24 words are already known, and 6 of them are due now, so a sprint opens with typed, gap and meaning reviews. Kalimat and Kilat are open.
- Home shows "Mode demo · progress asli aman".
- The widget snapshot and reminders are never written.

Turning it off drops the demo data and returns to the real store. Settings now scrolls, so the toggle can be reached at the medium detent.

## Why
The friend sees every card type in the first minute, and the real progress can't be touched.

## Alternatives dropped
- A demo build or a separate target: it needs another install, so it is too slow in the moment.
- Reusing the real store with a reset: it would destroy progress.
