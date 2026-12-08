# Wortweg

A native iPhone and iPad app (also on Mac) for learning German from zero to C1, fast: as much real learning per minute as possible, every day. Spaced repetition, dictation and minimal pairs in one endless run of short sprints, with game feel (haptics, combos, streaks) that rewards only real practice.

```mermaid
flowchart LR
    Go(["LOS!"]) --> Sprint["Sprint<br/>reviews · new cards · dictation · pairs"]
    Sprint --> Beat["Reward beat"] --> Sprint
    Sprint -. stop any time .-> Rings["Today's 4 rings<br/>form · input · output · fluency"]
```

**Status:** A1 complete: cards, dictation, pairs, output, fluency, 10 theme units with grammar drills, on-device writing correction, shadowing, the A1→C1 map, weekly recap, widget, Live Activity, Siri, Indonesian or English UI. A2+ content comes later ([0042](docs/decisions/0042-content-beyond-a1.md)).

## Docs
- [Learning plan](docs/learning-plan.md): the roadmap the app serves
- [Architecture](docs/architecture.md) · [Session flow](docs/session-flow.md) · [Design principles](docs/design-principles.md) · [Design system](docs/design-system.md) · [Mistakes and lessons](docs/lessons.md)
- [Decisions](docs/README.md#decision-index): why each choice was made and what was dropped

## Develop
Requires Xcode 27, iOS 27.

```bash
git config core.hooksPath .githooks   # enable pre-commit and pre-push checks
scripts/test.sh fast                  # lint + core tests
scripts/test.sh full                  # + app and UI tests on the simulator
```
