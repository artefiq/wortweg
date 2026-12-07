# 0001 · Record every decision

- **Status:** Accepted · 2026-12-07

## Context
Wortweg is built by one person over months, often in short bursts. Without a written trail, the reasons behind choices get lost and settled questions get debated again.

## Decision
Every product, design and technical decision gets one file in `docs/decisions/`, numbered in order, with four parts: **Context → Decision → Why → Alternatives dropped (and why)**. Decisions are written when they are made, not afterwards. A changed decision gets a new record that supersedes the old one; the old one is kept and marked `Superseded by NNNN`.

## Why
- The "dropped" section is the part that saves the most time later: it stops us from re-trying ideas we already rejected.
- Short files are easy to link from code comments and the README.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| One long design doc | Hard to link to a single decision; it rots as a whole |
| Decisions only in commit messages | Not discoverable; no room for alternatives |
| No docs ("the code is the doc") | Code shows *what*, never *why not* |
