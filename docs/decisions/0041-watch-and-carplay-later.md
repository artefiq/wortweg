# 0041 · Apple Watch and CarPlay: not now

- **Status:** Accepted · 2026-12-08

## Context
Both were on the wish list.

## Decision
Neither ships now.
- **Apple Watch:** reviews on the wrist need the review state on the watch. That means CloudKit sync or WatchConnectivity first ([0012](0012-local-swiftdata-cloudkit-ready.md) keeps data local, CloudKit-ready). Revisit after sync works.
- **CarPlay:** apps can only use CarPlay inside Apple's allowed categories (audio, navigation, and a few others), with an entitlement Apple grants on request. A learning app would have to be an **audio app**: a listen-only "hear the word, hear the meaning" playlist. Revisit if that mode is wanted, then request the entitlement.

## Why
Each needs a prerequisite that is bigger than the feature. Building them now would be a demo, not something used.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A Watch app showing only the count | The widget and complications already do that on the iPhone side |
| CarPlay without the entitlement | Not possible |
