# 0052 · Some day reviews are a gap or the German side

- **Status:** Accepted · 2026-12-09 (small first; tune after use)
- **Changes:** [0023](0023-typed-answers.md)
- **Changed by:** [0057](0057-meaning-choice.md) (the German side picks the meaning out of four), [0058](0058-hint-key.md) (gaps take hints)

## Context
Every day review showed the same Indonesian gloss and asked for the German. A learner can get good at that one link, "kereta → der Zug", and still miss *Zug* in another sentence, or remember a sentence as a string of sounds without knowing what each word does.

## Decision
One day review in four is a variant, picked from the card's review count so it rotates (`AnswerMode.for(_:card:)`):

| Reps | Mode | What you do | Graded by |
|---|---|---|---|
| 3, 11, 19… | **Gap** (`cloze`) | Read the card's German sentence with the word blanked out, plus its Indonesian, and type the missing word | `AnswerChecker.checkWord`: the word alone, a typed article is ignored, nouns still need their capital |
| 7, 15, 23… | **German side** (`recognize`) | See the German word, recall the meaning, reveal, Bisa / Lagi | Bisa Good · Lagi Again |
| all others | Produce | Unchanged | Unchanged |

- A gap is only used when the sentence holds the word exactly as written (254 of 307 A1 cards). Otherwise that review stays produce.
- A gap card stays silent until checked, then plays the whole sentence.
- All variants move the same FSRS schedule; there are no extra cards.

## Why
- Seeing the word in a sentence ties it to its use, not to one gloss.
- Going German → meaning trains the direction reading and listening need.
- One in four keeps most reviews as active recall, which the plan treats as the strongest.

## Not yet
- More than one sentence per card, so gaps do not repeat the same sentence ([0053](0053-more-example-sentences.md) when it lands).
- Gaps for inflected forms (*gehe* for *gehen*).
