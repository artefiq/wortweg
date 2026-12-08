# 0053 · Two more example sentences per word

- **Status:** Accepted · 2026-12-09
- **Builds:** [0009](0009-bundled-a1-starter-deck.md), [0052](0052-review-variants.md)

## Context
Each card had one example sentence. Kalimat, dictation and gaps all used it, so after a few passes the learner could answer from memory of that one string of sounds instead of from knowing the word.

## Decision
- A card may carry `examples`: more sentences, each with its Indonesian (`StudyCard.Example`). Cards without them load as before.
- When a sprint starts, each card moves to its next sentence by its review count (`usingSentence(reps)`): a new word meets the main sentence, later passes meet the extras in turn. The card keeps its id, so scheduling is unchanged.
- Every A1 card gets **two extra sentences**, A1 level, built from words already in the deck where possible. Like the rest of the deck they are `verified: false` until a tutor checks them ([0009](0009-bundled-a1-starter-deck.md)).
- Content is committed apart from code ([0011](0011-git-workflow.md)).

## Why
- The same word in three settings is learned as a word, not as part of one sentence.
- Rotating by review count needs no new stored state.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Sentences made on the device by the language model | New sentences each time, but at A1 a wrong sentence teaches a mistake |
| Separate cards per sentence | Triples the reviews for the same word |
