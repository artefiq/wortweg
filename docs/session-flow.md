# Session flow

## A run

```mermaid
flowchart LR
    Home(["Home<br/>LOS · Kartu hari ini"]) --> Build["Sprint builder<br/>due reviews → new cards (8 learning at most)<br/>+ dictation + minimal pair"]
    Build --> Items["Up to 12 items: 11 cards + 1 pair<br/>or ~3 min"]
    Items --> Beat["Reward beat (2 s)<br/>XP · combo · words · ring"]
    Beat --> Gate{"3 s window"}
    Gate -- "do nothing" --> Build
    Gate -- "Stop" --> Summary["Run summary<br/>time per strand"]
    Gate -- "Skip beat" --> Build
    Summary --> Home
```

Why sprints and auto-continue: [0003](decisions/0003-session-shape-endless-run.md). At most 8 words sit in their learning step at once; when all that is left is waiting, Home says when they come back ([0059](decisions/0059-learning-limit.md)).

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
    note right of Relearning: 4+ lapses: met again like a new word (0048)
```

## How each item is answered

| Item | Interaction | Grades it as |
|---|---|---|
| New card (encode) | See + hear, type it; the word fades as you type | Checker: right → Good, wrong → Again |
| 10-minute check (recognise) | See and hear the German, pick its meaning out of four ([0057](decisions/0057-meaning-choice.md)). A word forgotten 4+ times is encoded again instead ([0048](decisions/0048-hard-words-are-met-again.md)) | Right Good · wrong Again |
| Day review (produce) | Read the Indonesian, type the German with its article; Petunjuk shows colour, then start, then answer ([0058](decisions/0058-hint-key.md)) | Checker: correct Good · typo, lowercase noun or wrong article Hard ([0056](decisions/0056-wrong-article-rates-hard.md)) · wrong Again · after a hint at most Hard · last hint Again |
| Day review, every 4th (gap or German side) | Gap: type the word missing from its German sentence. German side: pick the meaning out of four ([0052](decisions/0052-review-variants.md)) | Gap: same checker on the word alone · German side: right Good · wrong Again |
| Dictation (last item of a sprint, once a card has graduated) | Listen at the ladder speed, type the sentence, see each word marked | % of words right; ≥ 90% counts as known, 100% locks in. Not an FSRS rating ([0026](decisions/0026-dictation.md)) |
| Minimal pair (middle of every sprint) | Hear one word, tap one of two; see which was played | correct / wrong; never requeued; not FSRS ([0028](decisions/0028-minimal-pairs.md)) |

Every card names its task in one line at the top ([0055](decisions/0055-instruction-on-every-card.md)). Why: [0005](decisions/0005-answer-modes.md), [0028](decisions/0028-minimal-pairs.md), [0006](decisions/0006-no-countdown-timers.md), [0023](decisions/0023-typed-answers.md), [0026](decisions/0026-dictation.md).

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

## Output and fluency

Two keys under LOS start their own runs (names: [0049](decisions/0049-home-key-names.md)). Neither moves a word forward in FSRS; a wrong Kilat pick on a known word sends it back to relearning, and Kalimat skips words being relearned ([0047](decisions/0047-fluency-lapses-and-output-words.md)).

| Key | Run | Item | Fills |
|---|---|---|---|
| Kalimat | 8 sentences from words already met and not being relearned | Read Indonesian, type the German sentence; ≥ 90% passes, "Jawabanku juga benar" accepts a variant | Output bar ([0029](decisions/0029-output-sentences.md)) |
| Kilat | Up to 20 known words, easiest first; needs 5 | Pick the meaning out of four; right moves on without reveal; wrong = Again in FSRS; pace shown afterwards | Fluency bar ([0030](decisions/0030-fluency-flash.md), [0057](decisions/0057-meaning-choice.md)) |

## Units (from the map)

```mermaid
flowchart LR
    Map["Jalan ke C1"] --> Unit["Unit: dialogue · grammar"]
    Unit --> Drill["Latihan: 8 gap / order drills"]
    Unit --> Shadow["Shadowing: hear, hold, say"]
    Unit --> Write["Tulis bebas: on-device correction"]
    Drill -->|80% first try| Dot["Dot filled on the map"]
    Write -->|each mistake| Cards["New mistake cards"]
```

Drills fill form; shadowing and writing fill output. Why: [0033](decisions/0033-theme-units-and-grammar.md), [0034](decisions/0034-ai-correction-and-shadowing.md). A weekly recap opens on the first launch of a new week ([0035](decisions/0035-weekly-recap-and-map.md)).

## Outside the app
Reminders at your usual hour and a Home/Lock Screen widget with the cards waiting ([0031](decisions/0031-reminders-and-widget.md)). Voice speed and app language in Pengaturan ([0032](decisions/0032-voice-speed-and-background-audio.md), [0039](decisions/0039-app-language.md)). A Live Activity follows a running sprint ([0038](decisions/0038-sprint-live-activity.md)); Siri can start one ([0037](decisions/0037-siri-shortcuts.md)).

Debug launch flags: `-uiTesting`, `-forceMode produce|encode|recognize|dictate|cloze`, `-pairFirst YES`, `-seedKnown N`.
