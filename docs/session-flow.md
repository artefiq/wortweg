# Session flow

## A run

```mermaid
flowchart LR
    Home(["Home<br/>LOS!"]) --> Build["Sprint builder<br/>due reviews → new cards<br/>+ dictation + minimal pair"]
    Build --> Items["~12 items<br/>or ~3 min"]
    Items --> Beat["Reward beat (2 s)<br/>XP · combo · words · ring"]
    Beat --> Gate{"3 s window"}
    Gate -- "do nothing" --> Build
    Gate -- "Stop" --> Summary["Run summary<br/>time per strand"]
    Gate -- "Skip beat" --> Build
    Summary --> Home
```

Why sprints and auto-continue: [0003](decisions/0003-session-shape-endless-run.md).

## One card

```mermaid
stateDiagram-v2
    [*] --> New: never seen
    New --> Encoding: show + play audio
    Encoding --> Learning: typed once, word hidden while typing
    Learning --> Review: FSRS graduates
    Review --> Review: Good / Easy (interval grows)
    Review --> Relearning: Again
    Relearning --> Review: recalled
```

## How each item is answered

| Item | Interaction | Grades it as |
|---|---|---|
| New card (encode) | See + hear, type it; the word fades as you type | Checker: right → Good, wrong → Again |
| 10-minute check (recognise) | Tap to reveal; swipe right / left or press Bisa / Lagi | Bisa Good · Lagi Again |
| Day review (produce) | Read the Indonesian, type the German with its article | Checker: correct Good · typo or lowercase noun Hard · wrong Again |
| Dictation (last item of a sprint, once a card has graduated) | Listen at the ladder speed, type the sentence, see each word marked | % of words right; ≥ 90% counts as known, 100% locks in. Not an FSRS rating ([0026](decisions/0026-dictation.md)) |
| Minimal pair | Hear one word, tap one of two | correct / wrong |

Why: [0005](decisions/0005-answer-modes.md), [0006](decisions/0006-no-countdown-timers.md), [0023](decisions/0023-typed-answers.md), [0026](decisions/0026-dictation.md).

## Input strand

```mermaid
sequenceDiagram
    actor You
    participant App as Wortweg
    participant Ext as YouTube / DW
    App->>You: Today: Nicos Weg A1 · Folge 4–6
    You->>Ext: Watch (start time saved)
    Ext-->>You: back to app
    App->>You: Minutes away, episodes watched (adjust, then save)
    You->>App: Paste 3–5 sentences
    App->>App: Minutes → Input bar · sentences → dictation from tomorrow
```

Why: [0008](decisions/0008-input-strand-tracked-outside.md), built as [0027](decisions/0027-input-timer.md).
