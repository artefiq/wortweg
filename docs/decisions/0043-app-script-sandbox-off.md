# 0043 · Script sandboxing off for the app target

- **Status:** Accepted · 2026-12-08

## Context
The app's "Embed widget" script ([0031](0031-reminders-and-widget.md)) copies `WortwegWidget.appex` into the app's PlugIns folder with `ditto`. With `ENABLE_USER_SCRIPT_SANDBOXING = YES`, Xcode's sandbox refused to let `ditto` read the files inside the appex in the default DerivedData folder. That broke `scripts/test.sh full` and the pre-push check.

## Decision
Only the app target sets `ENABLE_USER_SCRIPT_SANDBOXING = NO`. The project default stays `YES`, so the widget and test targets keep the sandbox.

## Why
The only script is ours, it is short, and it declares its input and output paths. Turning off the sandbox for this one target is the smallest change that makes the build reliable.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A standard "Embed App Extensions" copy phase | The new project format parses it but copies nothing (0031) |
| Build only in a scratch DerivedData folder | Hides the problem; Xcode and the hooks still use the default folder |
| Listing every file inside the appex as an input | The file list changes with every build; fragile |
