# 0037 · Siri and Shortcuts

- **Status:** Accepted · 2026-12-08

## Decision
App Intents with an `AppShortcutsProvider`, so they work with no setup:
- **Start sprint** and **Start quick round** open the app straight into the run.
- **Open map** opens the A1→C1 map.
- **Cards waiting** answers without opening the app, from the widget's snapshot ([0031](0031-reminders-and-widget.md)).

Intents set `AppRoute.shared.pending`; `RootView` acts on it.

Siri phrases are **English** ("Start a Wortweg sprint"), titles and answers follow the app language ([0039](0039-app-language.md)).

## Why
Siri does not support Indonesian, so English phrases are the only ones that can be spoken. The same intents also show in Spotlight, the Action button and Shortcuts.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Intents that run a sprint inside Siri | Card answering needs the screen |
| Indonesian phrases | Siri cannot hear them |
