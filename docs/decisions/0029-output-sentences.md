# 0029 · Output: write the card's sentence from Indonesian

- **Status:** Accepted · 2026-12-08
- **Builds:** [0025](0025-strand-time.md), [0026](0026-dictation.md)
- **Changed by:** [0047](0047-fluency-lapses-and-output-words.md) (words being relearned are left out), [0049](0049-home-key-names.md) (the key is now "Kalimat")

## Context
The output bar (20 min a day) had nothing to fill it. Output in the plan means producing German: writing and speaking.

## Decision
- **Key on Home:** **Tulis** (`home.output`), beside Kilat, under LOS. Faded with "Belum ada kata" until a card has been met.
- **Sprint:** 8 sentences, from cards that are past *new* and have an Indonesian sentence (`OutputPractice.pick`). Never-practised first, then the one written longest ago.
- **Item:** read the Indonesian sentence, type it in German. The answer is marked word by word with the dictation diff ([0026](0026-dictation.md)), then the German is spoken.
- **Pass:** ≥ 90% of words right. Under that, the sentence comes back at the end of the sprint.
- **"Jawabanku juga benar":** under 90%, a button accepts your answer as right. German word order and synonyms allow more than one correct sentence; the checker only knows one.
- **Not in FSRS:** writing the sentence does not change the word's schedule. Stored as an `Attempt` (kind `output`, score = share of words right).
- **Time** counts to the output strand, at most 120 s per sentence.

## Why
- Translating from the learner's language is the cheapest output task that can be checked without AI.
- The card's own sentence is known material, so the task is production, not guessing new words.
- The override keeps a strict checker from punishing a correct variant. Since this is a personal app ([0016](0016-personal-use-scope.md)), trusting the learner is fine.
- Keeping it out of FSRS: recalling a word and building a sentence around it are different skills. Mixing them would make the word's interval noisy.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Speaking with speech recognition | The recogniser accepts many wrong forms and fails on accents; feedback would be untrustworthy. Deferred, not rejected |
| Free writing with Foundation Models correction | Needs on-device model work and evaluation; later |
| Mixing output items into LOS sprints | Sprints are 3 minutes and FSRS-driven; a sentence takes 30–60 s and would crowd out reviews |
| Rating output as an FSRS answer | See Why |
| Exact-match only, no override | Correct answers marked wrong teach the wrong lesson |

## Not yet
- Speaking practice (shadowing, read-aloud).
- Captured sentences have no Indonesian, so they are not used here.
