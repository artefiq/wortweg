# Design system

Direction: **Puls · Fokus** ([0020](decisions/0020-direction-puls-fokus.md)). Principles: [design-principles.md](design-principles.md). Code: `wortweg/Design/`.

## Colour

| Token | Light | Dark | Use |
|---|---|---|---|
| `ground` | `#F5F4F0` | `#111113` | Background while thinking |
| `ink` | `#141414` | `#F2F2F0` | Text and primary buttons |
| `der` | `#2554FF` | `#8AA4FF` | Masculine nouns |
| `die` | `#D1234A` | `#FF8099` | Feminine nouns |
| `das` | `#0A7A46` | `#46D394` | Neuter nouns |

Flood palette (combo 3, 5, 10 and the sprint beat), each with its own ink for contrast:

| Flood | Ground | Ink |
|---|---|---|
| Gelb | `#FFD21F` | `#170803` |
| Blau | `#2346FF` | `#FFFFFF` |
| Rosa | `#FF8FC2` | `#170803` |
| Grün | `#19C27A` | `#06140D` |

## Spacing

Only these values. In code: `Spacing.xxs` … `Spacing.xxl` from `WortwegCore`.

| Token | pt | Typical use |
|---|---|---|
| `xxs` | 4 | Icon-to-label, tight stacks |
| `xs` | 8 | Between related items, chip padding |
| `s` | 16 | Screen side margin, card padding |
| `m` | 24 | Between sections |
| `l` | 32 | Large section breaks |
| `xl` | 48 | Top safe-area breathing room |
| `xxl` | 64 | Hero spacing |

Radii follow the same scale (8, 16, 24). Touch targets are at least 44 pt.

## Type

SF Pro, system font. Display text uses **Black weight, expanded width**; body and captions use the default width, semibold.

| Role | Size | Style |
|---|---|---|
| Hero number (home) | 200 | Black, expanded |
| Card word | up to 64, shrinks to fit one line | Black, expanded |
| Headline / XP | 56 | Black, expanded |
| Article, buttons | 24 | Bold, expanded |
| Meaning, captions | 17–28 | Semibold / bold, default width |

## Haptics catalogue (Core Haptics)

| Event | Pattern | Paired sound |
|---|---|---|
| Press any button | Rigid full-strength click on touch-down, soft 45% click on release ([0021](decisions/0021-tactile-key-buttons.md)) | none |
| Correct answer, typed or built | Two rising transients, plus a green glow and a pop ([0050](decisions/0050-right-answer-feedback.md)) | two-note wooden knock, a semitone higher per combo step |
| Correct answer, picked / flicked | One crisp transient (high sharpness) | picked: one short knock · flicked: none |
| Wrong answer | One soft, low-sharpness thud | none |
| Combo 3 / 5 / 10 | 2 / 3 / 4 transients, each stronger | combo chime, pitch rises |
| Swipe crosses threshold | Rigid tick going past 96 pt, soft tick coming back ([0024](decisions/0024-swipe-to-answer.md)) | none |
| Card graduates | Rising "click-click" | soft pop |
| Sprint done | Short celebration burst | fanfare (short) |
| 100% dictation | Words "lock in" one light tick each, 60 ms apart, up to 12 ([0026](decisions/0026-dictation.md)) | per-word click |

Sounds play in silent mode, like the German voice, and **Suara efek** in Settings turns them off ([0050](decisions/0050-right-answer-feedback.md)). Only the right-answer sounds exist so far; the others in this table are planned.
