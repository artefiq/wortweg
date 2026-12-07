# 0013 · Learning logic lives in a local Swift package

- **Status:** Accepted · 2026-12-07

## Context
FSRS scheduling, the answer checker, the dictation diff and the sprint builder decide whether the app teaches well. They need fast, thorough tests.

## Decision
A local package **`WortwegCore`** holds all pure logic: FSRS, answer checker, dictation diff, sprint builder, new-card rule, content parser, design tokens (spacing). It has **no UI and no SwiftData**. The app target links it. Tests use **Swift Testing** and run with `swift test` in seconds, no simulator.

See [architecture.md](../architecture.md).

## Why
Fast tests get run on every commit; slow tests get skipped. A hard boundary keeps logic out of views.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Logic inside the app target | Tests need the simulator; slow feedback |
| Several small packages | Overhead with no benefit at this size |
