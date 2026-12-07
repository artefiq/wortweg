# 0010 · UI in Indonesian first; switchable later

- **Status:** Accepted · 2026-12-07

## Context
Explanations are in Indonesian. The plan switches the phone to German from A2 for immersion.

## Decision
- The whole UI is **Indonesian** for now, built with a String Catalog so it can be switched.
- Later: a setting to switch the UI between **Indonesian, English and German** (German suggested at A2).
- Each card carries **one** translation language (Indonesian).

## Why
Indonesian is the fastest to read, so attention stays on the German. A String Catalog from day 1 makes the later switch cheap.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| English UI | Slower to read than your first language |
| German UI from day 1 | Too early at A1 |
| Indonesian + English translation on every card | Slower reviews, double the content work |
