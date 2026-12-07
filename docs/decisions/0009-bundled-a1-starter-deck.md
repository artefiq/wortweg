# 0009 · Ship a bundled A1 starter deck

- **Status:** Accepted · 2026-12-07 · Implemented 2026-12-07 (307 cards)

## Context
An SRS app with no cards has nothing to play on day one, and writing content in week 1 would compete with building.

## Decision
Bundle ~**300 A1 sentences** as JSON in `WortwegCore/Sources/WortwegCore/Resources/a1/`, one file per theme, in word-frequency order, each with article, plural, Indonesian translation and grammar tags. They are generated with AI help and marked `"verified": false` until a tutor checks them. Your own sentences arrive through the input capture ([0008](0008-input-strand-tracked-outside.md)).

## As built
- **307 cards in 10 theme files:** basics, people, food, home, city and transport, time and numbers, work and school, shopping, body and health, free time. Each file is in rough frequency order.
- **Learning order interleaves the themes one card at a time** (`Deck.interleave`). Every sprint then mixes topics, while each theme still starts with its most common words. Why: mixing topics is better for memory than learning in blocks, and a sprint of 12 words from one theme feels like a list.
- **Each card has:** id, article, word, plural, Indonesian gloss, a German example sentence and its Indonesian translation, tags (part of speech plus `irregular`, `separable`, `modal`, `n-declension`, `dative`) and `verified: false`.
- **Only nouns carry an article.** The deck tests enforce this, so the article colour always means grammatical gender.
- **The JSON is the source of truth**, edited directly. The file lives in the package so `swift test` can check it without the app.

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
