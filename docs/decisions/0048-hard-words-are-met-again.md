# 0048 · Hard words are met again like new words

- **Status:** Accepted · 2026-12-09
- **Changes:** [0023](0023-typed-answers.md)

## Context
A forgotten word goes to relearning and comes back as a 10-minute recognise check: see the German, reveal, Bisa / Lagi. For a word forgotten again and again that is too little. Recognising it is easy, and it was never firmly learned in the first place, so asking it more often does not help.

## Decision
- A card with **4 or more lapses** is a **hard word** (`AnswerMode.hardWordLapses`).
- While a hard word is in **relearning**, it is answered in **encode** mode instead of recognise: see it, hear it, type it once, with the word fading as you type. The same as the first meeting.
- Grading is unchanged: right is Good (back to review), wrong is Again (10 more minutes).
- In day reviews a hard word is produced like any other card.

## Why
- Repeated lapses mean the word was not encoded well. Seeing, hearing and typing it again rebuilds it; another quick check does not.
- Four lapses: one or two can be bad luck. By four, the pattern is clear.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Suspend hard words (Anki "leech") | Removes the word instead of fixing it |
| A separate "hard words" list | More screens; the card run already brings the word back |
| Show the encode screen on every review of a hard word | Day reviews should test recall, not give the answer |
