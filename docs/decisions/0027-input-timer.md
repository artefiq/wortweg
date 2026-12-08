# 0027 · Input timer: watch outside, come back, keep a few sentences

- **Status:** Accepted · 2026-12-07
- **Builds:** [0008](0008-input-strand-tracked-outside.md)
- **Changed by:** [0049](0049-home-key-names.md) (the Home key is now "Tonton")

## Context
25 of the 90 daily minutes are meaning-focused input: Nicos Weg first ([learning plan §4](../learning-plan.md)). 0008 decided the videos stay outside the app while the app keeps the time and the sentences. This record says how that is built.

## Decision
```mermaid
sequenceDiagram
    actor You
    participant Home
    participant Input as Input screen
    participant YT as YouTube
    Home->>Input: tap "Input · Nicos Weg A1 · Folge 4–6"
    Input->>YT: "Tonton di YouTube" (start time saved)
    YT-->>Input: back to the app (lands here automatically)
    Input->>You: minutes away, episodes watched (both adjustable)
    You->>Input: paste or type 3–5 sentences
    Input->>Home: Simpan: minutes → Input bar, sentences saved, next episodes
```

- **Assignment:** the next **3 episodes** of Nicos Weg A1 (76 in all), counting from where you stopped. When A1 runs out, the app says so ("Nicos Weg A1 selesai") instead of inventing episodes.
- **Link:** a YouTube **search** for the day's first episode, e.g. "Nicos Weg A1 Folge 4".
- **Timer:** the start time is saved when you leave, in settings, so a relaunch keeps it. Coming back to the app, even after it was closed, opens the Input screen with the minutes since you left: rounded, and **at most 60**.
- **You confirm:** minutes change in steps of 5 and episodes one at a time. Nothing counts until **Simpan**. **Batal** throws the watch away.
- **Sentences:** split at `.` `!` `?` and line breaks. Single words and repeats are dropped, and at most 10 are kept. They are saved as `CapturedSentence` and dictated **from the next day on**, before card sentences ([0026](0026-dictation.md)).
- **Home:** the Input key sits above LOS until the Input bar is full for the day.
- **Minutes** go to the input strand ([0025](0025-strand-time.md)).

## Why
- Time away is the honest measure: watching happens in another app, so the only thing Wortweg can know is when you left and when you came back.
- Confirming before counting stops a timer forgotten overnight from filling the bar. Steps of 5 match how people remember time ("about 20 minutes").
- Sentences from the episode, dictated the next day, close the plan's loop: episode → sentences → dictation. The night in between turns dictation into recall from long-term memory instead of copying what was just heard.
- A search link survives re-uploads and renamed videos. A hard-coded video ID would break silently.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Embedding the videos | Licensing ([0008](0008-input-strand-tracked-outside.md)) |
| Fixed YouTube or DW video links per episode | Break when videos move; 76 links to maintain |
| Counting time with no confirmation | One forgotten timer ruins the week's numbers |
| A countdown ("watch 25 minutes") | Against the no-timers rule ([0006](0006-no-countdown-timers.md)); input should follow the story, not the clock |
| Turning sentences into full vocab cards now | A card needs an Indonesian meaning. Typing one for every sentence would double the work, and machine translation is not wired up yet. Dictation needs only the German, so the sentences start there |
| Dictating them the same day | That would be copying from short-term memory, not listening |
| Storing the timer in SwiftData | It is a single setting that lives for one watch, so `UserDefaults` is enough. Learning data (minutes, sentences) is in SwiftData |
| A separate tab for input | Home already has the one place to start; one more key is lighter than a tab bar ([0004](0004-home-screen.md)) |

## Not yet
- After A1, the next course (Nicos Weg A2, Easy German) is only named, not assigned episode by episode.
- Captured sentences do not become vocab cards.
