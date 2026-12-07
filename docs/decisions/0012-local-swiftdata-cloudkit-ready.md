# 0012 · Local SwiftData now, CloudKit sync in week 8

- **Status:** Accepted · 2026-12-07

## Context
The original plan put SwiftData + CloudKit in week 1. There is only one device until the Mac app arrives in week 8, and CloudKit adds constraints (no unique constraints, all properties optional or defaulted, no `.deny` delete rules) and iCloud container setup.

## Decision
Store data **locally** with SwiftData. Write every model so it is **CloudKit-compatible from day 1** (defaults on all properties, optional relationships, no unique constraints). Add a **JSON export/backup** of cards and review history. Turn on CloudKit in week 8.

## Why
Same end result, without fighting sync issues while the core loop is still changing. The export means review history is never at risk.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| CloudKit from day 1 | Setup and debugging cost with no second device to sync to |
| Custom backend | Unneeded; CloudKit is free and built in |
