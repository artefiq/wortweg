# 0049 · Home keys say what they do

- **Status:** Accepted · 2026-12-09
- **Changes:** [0027](0027-input-timer.md), [0029](0029-output-sentences.md), [0039](0039-app-language.md)

## Context
The learner could not tell what **LOS**, **Input** and **Tulis** would start. *Tulis* was also easy to mix up with *Tulis bebas* in the units, which is a different practice.

## Decision
| Was | Now | English UI |
|---|---|---|
| Input | **Tonton** | Watch |
| Tulis | **Kalimat** | Sentences |
| Kilat | Kilat (unchanged) | Quick |
| LOS | **LOS** with the subtitle **Kartu hari ini** | LOS · Today's cards |

- *LOS* stays German: the learner likes it, and the subtitle says what it starts. This is the one key where 0039's "German stays German" still applies; the others use the interface language.
- The strand bars keep their names (Bentuk / Input / Output / Lancar). They name the four strands of the plan, not the keys.
- Shadowing and free writing already add their time to the output bar (`ShadowView`, `WriteView`), so nothing changes there.

## Why
A key should say what happens when you press it. "Kalimat" names what you practise; "Tonton" names what you do.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A subtitle under every key | Kalimat, Tonton and Kilat already say what they do once renamed |
| Rename LOS to "Kartu" | The learner prefers LOS |
| A one-time explanation sheet | One more thing to dismiss; clear names do the job |
