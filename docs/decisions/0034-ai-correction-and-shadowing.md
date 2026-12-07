# 0034 · Free writing with on-device correction, and shadowing

- **Status:** Accepted · 2026-12-08
- **Builds:** [0029](0029-output-sentences.md) · [0026](0026-dictation.md)

## Context
Output practice only checked sentences against a known answer. Free writing needs a corrector; speaking needed any practice at all.

## Decision
**Tulis bebas** (in each unit):
- The learner writes 3–5 sentences for the unit's task. Apple's **on-device** Foundation Models model returns a corrected text, up to 5 mistakes (wrong → right, one-line reason in Indonesian) and a short encouraging note, as a `@Generable` struct.
- **Guards** (`Correction` in WortwegCore): a mistake is kept only if its wrong part is in what was written and its right part is in the corrected text. If the corrected text keeps under **50 %** of the learner's words, the result is treated as untrusted (the model translated instead of correcting) and nothing is saved.
- Each kept mistake becomes a **card** (`MistakeNote` in SwiftData, tag `mistake`): front is the right form, the hint says what was written, the sentence is the corrected one. Mistake cards go to the front of the new-card queue.
- Time counts toward **output** (capped at 10 minutes per text).

**Shadowing** (in each unit):
- Hear a line, **hold** the key and say it, release. On-device `SpeechTranscriber` (or `DictationTranscriber` if unavailable) turns it into text; the same word diff as dictation marks it. 90 % or more is a pass.
- Time counts toward **output**.

## Why
- On-device: free, private (what the learner writes never leaves the phone), works offline.
- Making cards from one's own mistakes is the most targeted review there is.
- The guards exist because the model, asked in Indonesian, sometimes translated the German text. That case is detectable and cheap to reject.
- Hold-to-talk is clear about when the app listens and needs no silence detection.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Private Cloud Compute model | Needs a managed Apple entitlement; without it the framework traps |
| A cloud LLM API | Costs money, needs a key, sends the learner's text out |
| Pronunciation scoring per sound | Not available on device; word-level transcription is an honest proxy |
| Trusting the model's mistake list as is | Saw invented mistakes and translations in testing |

## Limits
Needs Apple Intelligence (iPhone 15 Pro or later). Shadowing on the simulator is untested; check it on a device.
