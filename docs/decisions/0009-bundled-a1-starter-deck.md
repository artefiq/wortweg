# 0009 · Ship a bundled A1 starter deck

- **Status:** Accepted · 2026-12-07

## Context
An SRS app with no cards has nothing to play on day one, and writing content in week 1 would compete with building.

## Decision
Bundle ~**300 A1 sentences** as JSON in `Content/a1/`, one file per theme, in word-frequency order, each with article, plural, Indonesian translation and grammar tags. They are generated with AI help and marked `"verified": false` until a tutor checks them. Your own sentences arrive through the input capture ([0008](0008-input-strand-tracked-outside.md)).

## Why
- Usable from the first build.
- Frequency order gives the most coverage per card learned.
- The `verified` flag keeps AI mistakes (articles, cases) visible instead of silently trusted.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Import an existing Anki deck | Licensing unclear; format and quality vary |
| Start empty | Nothing to practise in week 1 |
| Copy textbook sentences | Copyright |
