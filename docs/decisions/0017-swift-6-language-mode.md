# 0017 · Swift 6 language mode

- **Status:** Accepted · 2026-12-07

## Context
The template used Swift 5 mode with MainActor-by-default already on.

## Decision
`SWIFT_VERSION = 6.0` for all targets; the package uses tools version 6.2.

## Why
Strict concurrency checking costs little in an empty project and is painful to adopt later. Audio, speech and AI code is heavily concurrent.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Stay on Swift 5 mode | Data races only show up at runtime; migration grows with the codebase |
