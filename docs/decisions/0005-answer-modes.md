# 0005 · Answer modes: produce German, never pick it from tiles

- **Status:** Accepted · 2026-12-07

## Context
Duolingo's word tiles and multiple choice let you rebuild a sentence without really knowing it. Producing the language (typing, speaking) builds stronger memory than recognising it.

## Decision
| Situation | Mode |
|---|---|
| New card | See + hear the sentence (article and plural highlighted), then **type it once from the audio** |
| Review DE→ID (understand) | Audio plays → think → reveal → **swipe**: right = Good, left = Again, up = Easy, down = Hard |
| Review ID→DE (produce) | **Type the German.** Forgiving: `ae/oe/ue/ss` and `a"` count as umlauts/ß, one-letter typos are flagged but accepted. A wrong **article or ending is wrong**. |
| Minimal pairs | Two-button pick (the task really is telling two sounds apart) |

Over time ID→DE typing becomes the majority of reviews.

## Why
- Typing forces recall; swiping keeps recognition reviews fast.
- Articles and endings are what Indonesian speakers most often get wrong, so the checker is strict exactly there and lenient on keyboard noise.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Word tiles / multiple choice | Guessable; teaches very little |
| Anki-style four buttons | Slower than a swipe; same information |
| Strict exact-match typing | Punishes keyboard slips, not German mistakes |
