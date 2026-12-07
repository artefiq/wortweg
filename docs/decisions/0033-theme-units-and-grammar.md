# 0033 · A1 theme units with grammar drills

- **Status:** Accepted · 2026-12-08
- **Builds:** [0029](0029-output-sentences.md)

## Context
The deck taught words in themes, but there was no place for grammar, and the themes were invisible: the learner could not see "where am I in A1".

## Decision
- `WortwegCore/Resources/units/a1.json`: **10 units**, one per deck theme file (`01-grundlagen` … `10-freizeit`). Each has a short dialogue, a free-writing task, and **one grammar point**: explanation, a table, examples and **8 drills**.
- Grammar order: sein/haben, Präsens, Akkusativ *ein*, nicht/kein, verb second, separable verbs, modal verbs, possessives, Imperativ, Perfekt.
- Two drill kinds only: **gap** (type the missing word; case, ä/ae and spaces are forgiven) and **order** (tap tiles into a sentence; tiles are a seeded shuffle, never already in order).
- A missed drill comes back once at the end. Only **first tries** count. **80 %** first-try right marks the grammar point mastered and fills its dot on the map ([0035](0035-weekly-recap-and-map.md)).
- Drill time counts toward **form**.

## Why
- One point per unit keeps a unit finishable in one sitting.
- Gap and order cover form and word order, the two A1 grammar problems, with input that is fast on a phone.
- First-try scoring stops a "try until right" loop from counting as mastery.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Multiple choice | Recognising a form is easier than producing it; too easy to pass |
| Grammar as flashcards | Rules are not facts to recall; they need use in sentences |
| Several points per unit | Units become long; mastery gets blurry |
| Generated drills | Unreviewed German in a beginner's drill is a real risk; hand-written for A1 |
