# 0038 · A Live Activity for the running sprint

- **Status:** Accepted · 2026-12-08

## Decision
Starting a sprint starts a Live Activity (`SprintActivityAttributes` in WortwegCore, drawn by the widget extension): the run's name, **cards done / total**, the combo, and time **counting up**. Lock Screen and Dynamic Island. It updates on every answer and ends at once when the run ends or the learner leaves the run screen. Not started in UI tests.

## Why
Leaving mid-sprint (a message, a call) is the commonest way a sprint dies. A visible "7/12" is a pull back.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A countdown timer | Time pressure was ruled out in [0006](0006-no-countdown-timers.md); count-up only |
| Keeping the activity after the sprint | Nothing to act on; clutter |
| Push-updated activities | No server; the app updates it locally |

## Limits
Simulator screenshots did not show the activity's content though the system created it; check the look on a device.
