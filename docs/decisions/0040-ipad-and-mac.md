# 0040 · iPad, and Mac as "Designed for iPad"

- **Status:** Accepted · 2026-12-08

## Decision
- **iPad:** the app and widget target iPhone and iPad (`TARGETED_DEVICE_FAMILY 1,2`), all four orientations on iPad. Screens keep a **640-point column**, centred (`readableColumn()`), on the same ground colour.
- **Mac:** the iPad app runs on Apple silicon Macs as **Designed for iPad** (builds for "My Mac (Designed for iPad)"). No Mac Catalyst target.

## Why
- The design is a column of huge type and big keys; stretching it across 13 inches loses its weight. A column also keeps line length readable.
- Designed for iPad gives a Mac app for free. Catalyst would mean a second set of build settings and testing for little gain.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A two-pane iPad layout | Sprints are one card at a time; a second pane has nothing to show |
| Mac Catalyst | Cost above |
| A native macOS app | Far more work; the iOS app already fits a window |

## Limits
iPad checked on the simulator (Home); the Mac build compiles but has not been run.
