# 0023 · Typed answers: which cards, how they are graded, how it feels

- **Status:** Accepted · 2026-12-07
- **Builds on:** [0005](0005-answer-modes.md) (produce German), [0015](0015-native-feel-rules.md) rule 3 (keyboard stays up), [0022](0022-fsrs-5-scheduler.md) (FSRS)
- **Changed by:** [0048](0048-hard-words-are-met-again.md) (hard words in relearning are encoded again), [0052](0052-review-variants.md) (one day review in four is a gap or the German side), [0056](0056-wrong-article-rates-hard.md) (wrong article = Hard), [0057](0057-meaning-choice.md) (recognise = pick the meaning), [0058](0058-hint-key.md) (Petunjuk)

## Decision

### Which mode a card gets
Chosen from the card's review phase (`AnswerMode.for`), not by chance:

| Phase | Mode | What you do |
|---|---|---|
| new | **Encode** | See the word (article colour), hear it, then type it. The headword, plural and German example fade as soon as you start typing, so you write from the sound, not by copying |
| learning / relearning (10-minute check) | **Recognise** | See the German, tap to reveal, Bisa / Lagi |
| review (day intervals) | **Produce** | See the Indonesian meaning and sentence, type the German with its article |

Every card goes encode → recognise → produce, so **typing becomes most reviews within days**, as 0005 asked. The 10-minute check stays quick on purpose: it only has to catch a word that did not stick, and a full typing round there would double the cost of each new word.

### Grading (`AnswerChecker`, in WortwegCore, 49 core tests)

| You type (for *der Zug* / *machen*) | Verdict | FSRS rating |
|---|---|---|
| `der Zug`, `Der  Zug.` | correct | Good |
| `die Tuer`, `Tu"r` → Tür | correct, flagged "ditulis die Tür" | Good |
| one slip away from the end: `der Bhanhof`, `der Man` | almost: typo | Hard |
| `der zug` | almost: nouns take a capital | Hard |
| `die Zug`, `Zug` (no article) | wrong article | Again |
| `mache`, `der Tische` | wrong ending | Again |
| words of 3 letters or fewer, any slip | wrong | Again |

- **Endings:** a difference in the last two letters is a German mistake (*mache / machen*), not noise. On nouns, which appear in their base form, only *added* letters count as an ending (*Tische*); a slip like *Man* for *Mann* is a typo.
- **Short words** get no typo tolerance: on *Zug*, one letter changes the word.
- **Hard is a real rating** now. Typed answers can tell "nearly" from "knew it" without asking you to grade yourself, which is why 0022 kept the buttons at two.

### Feel
- The **text field stays mounted** between typing cards, so the keyboard never drops and pops back. Return checks; Return again (or *Lanjut*) moves on.
- A **clean answer moves on by itself** after 650 ms. A flagged or wrong one **waits for Return**, so the correction can be read. That is one keystroke, never a reach for a button.
- After checking, the **feedback line replaces the ä ö ü ß row**, right above your answer, which is shown struck through if wrong. The card above shows the right word slamming in, in its article colour.
- The German is spoken after every check. On produce cards it is not spoken before, since that would give the answer away.
- Autocorrect and autocapitalisation are off. The keyboard would "fix" German into English and hide your own spelling.

### Testing hook
Debug builds accept `-forceMode produce|encode|recognize` so each mode can be checked in the simulator and in UI tests without waiting days for real reviews.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Type the whole example sentence | That is dictation's job (a later card type); per-word typing keeps reviews fast |
| Random mix of modes | Unpredictable difficulty; the phase already says how well the card is known |
| Produce mode for the 10-minute check too | Doubles the cost of every new word on day 1 |
| Auto-advance after wrong answers | No time to read the correction |
| Umlaut keys inside the system keyboard toolbar | Glass styling does not match the key buttons; a row in the layout moves with the keyboard just as well |
| Insert ä ö ü ß at the cursor | Needs text-selection tracking; appending covers typing in order. Revisit if editing mid-word turns out common |
