# 0039 · App language: Indonesian by default, English as an option

- **Status:** Accepted · 2026-12-08
- **Changed by:** [0049](0049-home-key-names.md) (only LOS stays German)
- **Builds:** [0010](0010-ui-language-indonesian-first.md)

## Context
The UI was Indonesian only, with strings in code. A setting to switch language was requested.

## Decision
- **String Catalogs** (`wortweg/Localizable.xcstrings`, `WortwegCore/Resources/Localizable.xcstrings`, `wortweg/AppShortcuts.xcstrings`). Indonesian is the **source language**; English is translated. Computed strings use `String(localized:)`.
- **Indonesian by default even on an English iPhone**: on first launch the app writes `["id"]` to its own `AppleLanguages`.
- **Pengaturan → Bahasa aplikasi**: Indonesia | English. It writes the same `AppleLanguages` key that iOS's per-app language setting uses, so both stay in step. Takes effect at the next launch (the sheet says so).
- **Only the interface changes.** Word meanings, unit texts, grammar explanations and the corrector's notes stay Indonesian. German stays German ("Karten warten.", "LOS").

## Why
- Indonesian-first is the point of the app; iOS's normal rule (follow the device) would have shown English to most testers.
- Translating the deck is a content project, not a setting; an English learner would also need different explanations.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Only iOS Settings → Wortweg → Language | Hidden; and the default would follow the device |
| Switching live, without relaunch | Needs every string lookup to take a locale; a relaunch is rare and honest |
| Translating card meanings to English | Large content job; out of scope |
