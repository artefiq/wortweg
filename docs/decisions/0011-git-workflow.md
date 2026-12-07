# 0011 · Git workflow and local quality gates

- **Status:** Accepted · 2026-12-07

## Context
`main` must always build. GitHub is used only to store code; no CI.

## Decision
- **Conventional Commits** (`feat(srs): …`, `fix(dictation): …`, `content(a1): …`, `docs: …`), several small commits per coding session. Content is committed separately from code.
- **Hooks** in `.githooks/`, enabled with `git config core.hooksPath .githooks`:
  - `pre-commit` → `scripts/test.sh fast`: `swift-format lint --strict` + `swift test` on `WortwegCore` (seconds).
  - `pre-push` → `scripts/test.sh full`: the above + app unit tests and UI tests on the iPhone 17 simulator.
- **Lint/format with `swift-format`**, which ships with the Xcode toolchain. Config in `.swift-format`.
- Secrets live in git-ignored `*.local.xcconfig`.
- Milestone tags: `v0.1-mvp`, `v0.2-units`, `v0.3-ai-speech`, …

## Why
Hooks catch breakage before it lands, with no CI to maintain. `swift-format` needs no install and keeps style consistent.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| SwiftLint | Not installed; an extra Homebrew dependency for a one-person project |
| GitHub Actions | Costs setup and macOS minutes; hooks give the same safety locally |
| One big commit per day | Hard to review and revert |
