# Mistakes and lessons

Every bug, wrong first fix and tooling trap goes here, with the fix in the same pass. Each entry says what happened, why, what fixed it, and the rule to keep. Decisions that changed because of a mistake also get a note in their ADR.

## App

### The meaning options reshuffled under the finger (2026-12-13)
- **What:** tapping a wrong meaning struck through a different word: the four options changed the moment one was tapped.
- **Why:** the question is seeded by the card's review count and built from the words already met. Answering saves the review, which changes both, and SwiftUI redrew the keys from a fresh question.
- **Fix:** `RunView` keeps the question as it was when tapped (`answeredQuestion`) until the next card. The UI test now checks the labels before and after the tap.
- **Rule:** anything a view derives from the store must be frozen before the action that writes to the store. Check what a tap leaves on screen, not only where it leads.

### Meaning options came back in the same order (2026-12-13)
- **What:** a word that came round again showed its four options in exactly the same places, so the position of the right answer could be remembered instead of its meaning.
- **Why:** the shuffle was seeded by card id and review count only. That was stable on purpose, so redraws would not reshuffle, but it was also stable across turns and launches.
- **Fix:** the seed also takes a per-launch salt and the card's place in the sprint.
- **Rule:** a seed for "stable while shown" must change every time the thing is shown again. Seed by the showing, not only by the item.

### The meaning choice moved on before the voice finished (2026-12-13)
- **What:** after a pick, the next card came up while the word was still being spoken, and there was no time to read the example.
- **Why:** the auto-advance timers (700 ms / 2.2 s) were set by feel, not by how long speech and reading take.
- **Fix:** after a pick only the right option (and a wrong pick) stays, and a Lanjut key moves on. Only Kilat still moves on by itself.
- **Rule:** never auto-advance off a screen that is still speaking or that shows something new to read. Let the learner say when.

### A tap on LOS was lost in a full UI-test run (2026-12-13)
- **What:** `testCardBeatMovesOnByItself` failed once in a full run: after 60 s the app was still on Home with 0 minutes studied. Alone, it passed six times in a row.
- **Why (most likely):** Home was wrapped in a `TimelineView` that rebuilt all of it every 5 s, so the countdown stayed fresh. A tap landing during a rebuild was dropped.
- **Fix:** only the countdown line ticks; Home rebuilds once, when the first waiting word comes due (`homeTick` in `RootView`). Two full runs passed afterwards.
- **Rule:** never redraw a whole screen on a timer to refresh one number. Put the timer around that number. Run the full UI suite at least twice before calling a timing change done.

### "Benar · pakai petunjuk" hid the article note (2026-12-13)
- **What:** after a hint, a wrong article showed the hint message instead of "artikelnya der Mann".
- **Fix:** the hint message only replaces a clean answer's note; flagged answers keep their own.
- **Rule:** when two notes can apply, the one that says what to fix wins.

### The answer field vanished after a right answer (2026-12-09)
- **What:** in the grammar gap drill, the answer box was there on question 1 and gone from question 2 on, on the iPhone and in the simulator. The keyboard still came up.
- **Why:** the right-answer pop (`RightPop`) wrapped its content in a `keyframeAnimator`. Around a focused `TextField` that left the field invisible after the pulse. The card answer bar (`AnswerBar` in `RunView`) used the same pop.
- **Fix:** 41a4581, the pop is now a plain `scaleEffect` + `withAnimation`. Noted in [0050](decisions/0050-right-answer-feedback.md).
- **Rule:** never put `keyframeAnimator` around a text field. When checking a typed screen, answer one question right and look at the **next** one.

### The gap drill field read as no field (2026-12-09)
- **What:** the learner said typed tasks had "no text box". The field was a bare 2 pt underline with a faint placeholder.
- **Fix:** 2ab7618, the same filled box and ä ö ü ß keys as `AnswerBar`. Noted in [0050](decisions/0050-right-answer-feedback.md).
- **Mistake on top:** that fix was checked on question 1 only and reported as done. The real bug (above) showed on question 2. Check the screen the user describes in the state they were in.

### Berhenti after Kilat or Kalimat started another round (2026-12-09)
- **What:** the beat moved on by itself after 3.6 s, so a late tap on Berhenti landed on a fresh practice run.
- **Wrong first fix:** stopping the countdown on the first touch. In the simulator test the run still restarted.
- **Fix:** 8a6be17, practice runs have no countdown and wait for Lanjut or Berhenti; only the card queue keeps it ([0054](decisions/0054-beat-waits-after-practice.md)). Touch-to-stop on the card-queue beat is now covered by two UI tests (`testCardBeatMovesOnByItself`, `testTouchStopsCardBeatCountdown`), both passing in the simulator.
- **Rule:** a timer that acts for the user must lose every race with a tap; prefer no timer where the step is a choice.

### The old answer stayed in the field on the next card (2026-12-08)
- **What:** after Lanjut, the next card showed the previous typed answer.
- **Why:** `AnswerBar` locked the answer with `onChange(of: text)`, which also undid the parent's clear when the next card came.
- **Fix:** b1af152, the lock sits on the field's own binding (`typing`), so only typing is ignored while the result shows.
- **Rule:** lock user edits at the binding, not with `onChange` that reverts every change. `DrillView` still uses an `onChange` lock; it works only because `next()` clears `verdict` before `typed`. Keep that order.

### Shadowing crashed on Allow and asked for permission mid-hold
- **What:** accepting the microphone/speech prompt crashed the app; the prompt and the speech model download also started while the key was held.
- **Why:** iOS calls the permission answer and the audio tap on background queues; a main-actor closure there traps.
- **Fix:** a765a4d, permission and model download happen when the screen opens; the callbacks are nonisolated and the tap is built outside the main actor.
- **Rule:** closures handed to AVFoundation or Speech are not on the main actor. Ask for permissions before the gesture that needs them.

## Product

### Learning felt like failing every session (2026-12-13)
- **What:** the learner was fed up: words did not stick, typed answers were wrong all the time, some cards did not say what to do, and the goal of Bisa / Lagi was unclear.
- **Why:** each choice made sense alone, but together they made the first days steep. A word was seen once, checked by self-grading, and the next day had to be typed cold with its article, where a wrong article counted as forgetting the whole word. Up to 25 new words a day kept piling on top.
- **Fix:** one instruction line per card ([0055](decisions/0055-instruction-on-every-card.md)), wrong article = Hard ([0056](decisions/0056-wrong-article-rates-hard.md)), pick the meaning instead of Bisa / Lagi ([0057](decisions/0057-meaning-choice.md)), a Petunjuk key ([0058](decisions/0058-hint-key.md)), and at most 8 words being learned instead of a daily rate ([0059](decisions/0059-learning-limit.md)).
- **Rule:** judge a learning rule by the whole path of one word over its first three days, not by the step alone. Prefer checks the app makes over grades the learner gives.

## Content

### Clumsy example sentences (2026-12-09)
- **What:** some generated extra sentences were unnatural (04 neu/öffnen, 06 Montag/Zahl, 08 grün, 09 Bauch, 10 Wetter).
- **Fix:** rewritten by hand before f33a9b1. They stay `verified: false` until a tutor checks them ([0053](decisions/0053-more-example-sentences.md)).
- **Rule:** read every generated sentence before committing content.

## Tooling

| Trap | What to do |
|---|---|
| The project is `wortweg.xcodeproj`, not `project.xcodeproj` | Use the real name in `xcodebuild -project` |
| Device `xcodebuild … build -quiet` prints `error: … exit code 0` | Not a failure; check that `Debug-iphoneos/wortweg.app` exists and install it |
| `simctl launch` right after `install` can leave the app in the background | Launch again |
| The pre-push `full` test run shuts the simulator down | Boot it again (`attach`) before driving it |
| A swipe right after a sheet opens may not scroll, so a tap by coordinate lands on the wrong control | Screenshot after each scroll before tapping |
| A UI test that taps `answer.bisa` 12 times fails mid-sprint: `-forceMode recognize` does not cover sound-pair cards, which show `pair.0` / `pair.1` | Answer whatever card is up until `beat.stop` appears |
| `swift-format` is not on PATH | Use `xcrun swift-format`; the hooks already do |
