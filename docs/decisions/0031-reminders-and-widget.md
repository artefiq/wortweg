# 0031 · Reminders and a widget for cards waiting

- **Status:** Accepted · 2026-12-08
- **Builds:** [0015](0015-native-feel-rules.md), [0022](0022-fsrs-5-scheduler.md)

## Context
Spaced repetition only works when you come back on the day cards are due. Nothing outside the app said so.

## Decision
```mermaid
flowchart LR
    App["App goes to background<br/>or a sprint ends"] --> Snap["DueSnapshot<br/>(app group defaults)"]
    App --> Plan["Plan up to 3 reminders<br/>at the usual hour"]
    Snap --> Widget["Widget counts forward<br/>on its own timeline"]
```

**Reminders**
- **Hour:** the median hour of your answers in the last 14 days; 19:00 until there are any (`Reminder.usualHour`).
- **Days:** today if that hour is still ahead and you have not studied today, then the next days: **3 at most**. Opening the app plans them again. After 3 days away it goes quiet.
- **Text:** "12 kartu menunggu. Satu sprint, 3 menit." **No reminder when nothing waits.**
- **Permission:** asked once, after the first finished sprint, not at launch. Can be turned on and off in Pengaturan (gear on Home). When denied, Pengaturan says so and links to iPhone Settings.

**Widget**
- Home Screen small and medium, Lock Screen circular, rectangular and inline. Shows the number waiting, "kartu menunggu" and *Bentuk x/25 mnt*.
- The widget cannot open the app's database, so the app saves a `DueSnapshot` to the app group `group.com.artefiq.wortweg`: due now, new cards left today, new per day, and the due times of upcoming cards. The widget counts forward from it and redraws at each due time and at midnight.
- Tapping it opens the app.

**Build:** the widget is the `WortwegWidget` app-extension target. The new Xcode 27 project format did not embed it through a copy phase (it parsed but copied nothing), so an **"Embed widget" script phase** copies the `.appex` into `PlugIns`.

## Why
- The usual hour finds time you already have; a fixed hour you have to pick is one more setting.
- Three nudges, then silence: reminders that never stop get turned off, and then there are none.
- No "0 cards" reminder: it would be noise.
- Asking after a sprint, when the value is clear, gets a better answer than a prompt on first launch.
- Counting forward from a snapshot keeps the widget right for days without waking the app.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| A fixed time picker | One more decision; the habit is already in the data |
| Daily repeating notification | Cannot carry the count; keeps going forever |
| Streak-loss guilt texts | Against the plan's "fast, not anxious" tone |
| Background refresh to recount | Unreliable timing; the snapshot is exact |
| Sharing the SwiftData store with the widget | Moving the store breaks existing data and adds migration risk for one number |
| Copy-files embed phase | Silently did not copy in the new project format |

## Not yet
- Notification delivery is tested by unit tests on the dates, not end to end on a device.
- Widget interactions (start a sprint from the widget).
