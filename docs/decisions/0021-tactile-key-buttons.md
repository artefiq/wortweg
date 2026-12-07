# 0021 · Buttons are physical keys

- **Status:** Accepted · 2026-12-07
- **Amends:** rule 5 of [0015](0015-native-feel-rules.md)

## Context
You asked for buttons that feel like you are tapping a button. The first build shrank a flat shape to 95% with a light tick. That reads as "something reacted", not as "I pressed something": a shrink has no direction, and a light tick at the same strength on press and release feels like a notification.

## Decision
Every button is a **key**, implemented by `KeyButtonStyle`:

| Part | What it does | Why |
|---|---|---|
| Ledge | A second shape 8 pt (`Spacing.xs`) below the face; the close button uses 4 pt | Depth you can see before touching tells you it can be pressed |
| Travel | On touch-down the face moves down 8 pt onto the ledge in 60 ms (`snappy`); a 6% shade darkens it | Real keys move away from your finger; 60 ms is fast enough to feel welded to the finger |
| Return | On release the face springs back up (0.32 s, bounce 0.5) | The small overshoot is the "spring under the key" |
| Haptics | **Touch-down:** rigid impact at full intensity (the click). **Release:** soft impact at 45% (the return) | Two-phase haptics are what a mechanical switch feels like; the down-click is the strong one |
| Answer keys | Lagi/Bisa skip the release click | Their result haptic (correct tick or wrong thud) fires right after release; two events together blur |
| Ledge colour | Primary key: the face darkened 28%. Secondary key: the ground tinted 28% towards ink (face is 12%) | Darkening a dark grey face makes its ledge vanish on the dark ground. A ground-to-ink tint is darker than the face in light mode and lighter in dark mode, so the edge always shows (checked on the simulator in both) |
| Reduce Motion | Return uses a plain 0.12 s ease, no bounce | Respects the system setting |

Heights stay as before (face + ledge = 96 / 88 / 72 pt), so layouts did not move.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Keep the 95% squish | Did not feel like a button (your feedback) |
| Drop shadow that shrinks on press | A soft shadow reads as "floating card", not as a key; also costs an offscreen render pass per button |
| Same haptic on press and release | Feels like a buzz, not a switch |
| Click sound on press | Sounds must respect the silent switch and add a setting; haptics alone carry it for now. Revisit with the sound pass |
