# Wortweg

A native iPhone app for learning German from zero to C1, fast: as much real learning per minute as possible, every day. Spaced repetition, dictation and minimal pairs in one endless run of short sprints, with game feel (haptics, combos, streaks) that rewards only real practice.

```mermaid
flowchart LR
    Go(["LOS!"]) --> Sprint["Sprint<br/>reviews · new cards · dictation · pairs"]
    Sprint --> Beat["Reward beat"] --> Sprint
    Sprint -. stop any time .-> Rings["Today's 4 rings<br/>form · input · output · fluency"]
```

**Status:** project setup. MVP target: week 3 ([plan](docs/learning-plan.md#66-build-order)).

## Docs
- [Learning plan](docs/learning-plan.md): the roadmap the app serves
- [Architecture](docs/architecture.md) · [Session flow](docs/session-flow.md) · [Design principles](docs/design-principles.md) · [Design system](docs/design-system.md)
- [Decisions](docs/README.md#decision-index): why each choice was made and what was dropped

## Develop
Requires Xcode 27, iOS 27.

```bash
git config core.hooksPath .githooks   # enable pre-commit and pre-push checks
scripts/test.sh fast                  # lint + core tests
scripts/test.sh full                  # + app and UI tests on the simulator
```
