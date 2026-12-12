# 0055 · One instruction line on every card

- **Status:** Accepted · 2026-12-13

## Context
The learner said that sometimes the screen did not say what to do. Some modes had a small label ("Tulis dalam bahasa Jerman", "Isi yang kosong"), the new card had none, and the recognition card only had a hint line at the bottom.

## Decision
Every card shows one line at the top, in the same place and style, worded the same for the same kind of card (`CardFace.instruction`):

| Mode | Line |
|---|---|
| New card (encode) | Dengarkan, lalu ketik katanya |
| 10-minute check, German side, Kilat | Pilih artinya ([0057](0057-meaning-choice.md)) |
| Day review (produce) | Tulis bahasa Jermannya, pakai der/die/das (nouns) · Tulis bahasa Jermannya |
| Gap | Isi kata yang hilang |
| Dictation | Dengarkan, lalu tulis kalimatnya · *speed* |
| Minimal pair | Kamu dengar yang mana? · *contrast* |
| Kalimat | Tulis kalimat ini dalam bahasa Jerman |

The labels that each mode had in its own place are gone.

## Why
- A fixed line in a fixed spot is read once and then recognised at a glance.
- Saying "pakai der/die/das" on produce cards tells the learner the article is part of the answer before they are graded on it.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A one-time tutorial | Forgotten by the next day; does not help on a mode met for the first time a week later |
| Instructions only on the first card of each mode | Needs state per mode, and the learner said "kadang", not only the first time |
