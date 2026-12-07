# Design system

Style family: "German-flavoured bold" ([0014](decisions/0014-visual-style-and-spacing.md)). Colour variant: **pending** (A · Papier, B · Nacht or C · Bahn).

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

System fonts so Dynamic Type works: SF Pro Rounded (variants A and B) or SF Pro (variant C). Headings black weight, body semibold.

## Haptics catalogue (Core Haptics)

| Event | Pattern | Paired sound |
|---|---|---|
| Press any button | Light transient on touch-down | none |
| Correct answer | One crisp transient (high sharpness) | short rising tone |
| Wrong answer | One soft, low-sharpness thud | low muted tone |
| Combo 3 / 5 / 10 | 2 / 3 / 4 transients, each stronger | combo chime, pitch rises |
| Swipe crosses threshold | Detent tick (once per crossing) | none |
| Card graduates | Rising "click-click" | soft pop |
| Sprint done | Short celebration burst | fanfare (short) |
| 100% dictation | Words "lock in" one tick each | per-word click |

Sounds respect the silent switch and can be turned off. German audio always plays on headphones. Why: [0015](decisions/0015-native-feel-rules.md).
