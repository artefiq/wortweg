# Architecture

## Modules

```mermaid
flowchart TB
    subgraph App["wortweg (iPhone app, SwiftUI)"]
        Views["Screens<br/>Home · Run · Cards · Map · Me"]
        Feel["Feel layer<br/>Core Haptics · sounds · springs"]
        Audio["Audio<br/>AVSpeechSynthesizer · cache"]
        Store["Persistence<br/>SwiftData (local, CloudKit-ready)"]
    end
    subgraph Core["WortwegCore (local Swift package, no UI)"]
        FSRS["FSRS scheduler"]
        Checker["Answer checker<br/>umlauts · typos · articles"]
        Diff["Dictation word diff"]
        Sprint["Run queue · Sprint<br/>Scheduler"]
        Rate["New-card rule"]
        Parser["Deck loader"]
        Tokens["Design tokens<br/>Spacing"]
    end
    Content[("Resources/a1/*.json<br/>(inside WortwegCore)")]
    Views --> Feel & Audio & Store
    Views --> Sprint & Checker & Diff & Tokens
    Store --> Sprint --> FSRS & Rate
    Store --> Parser --> Content
```

Rule: anything that decides *what* or *whether* (scheduling, grading, ordering) lives in `WortwegCore` and is unit-tested. The app only decides *how it looks and feels*. Why: [0013](decisions/0013-core-logic-in-local-package.md).

## Stored now
| SwiftData model | What | Core type |
|---|---|---|
| `CardProgress` | One row per card answered at least once: phase, stability, difficulty, due, reps, lapses | `ReviewState` |
| `ReviewLog` | Every answer: card, rating, time, days since the last review | — |
| `StudyDay` | Seconds per strand per local day ([0025](decisions/0025-strand-time.md)) | `StrandTime` |
| `Attempt` | Non-FSRS practice: kind `dictation` · `pair` · `output` · `fluency` · `grammar` · `shadow`, ref, speed, score | `MinimalPairs.Attempt` |
| `MistakeNote` | A mistake from free writing (wrong, right, why, sentence) that became a card ([0034](decisions/0034-ai-correction-and-shadowing.md)) | `StudyCard.mistake` |
| `CapturedSentence` | Sentences kept after input ([0027](decisions/0027-input-timer.md)) | — |

Outside SwiftData: the `WortwegWidget` extension reads a `DueSnapshot` that the app writes to the app group `group.com.artefiq.wortweg` ([0031](decisions/0031-reminders-and-widget.md)). The same extension draws the sprint's Live Activity from `SprintActivityAttributes` ([0038](decisions/0038-sprint-live-activity.md)). Siri intents read the snapshot too ([0037](decisions/0037-siri-shortcuts.md)).

Units and grammar drills come from `Resources/units/a1.json` ([0033](decisions/0033-theme-units-and-grammar.md)). Strings live in String Catalogs, Indonesian as source ([0039](decisions/0039-app-language.md)).

Cards themselves are not stored: they come from the bundled JSON each launch, joined by `cardID`. Why and how scheduling works: [0022](decisions/0022-fsrs-5-scheduler.md).

## Data model (target)

```mermaid
erDiagram
    CARD ||--o{ REVIEW_LOG : "reviewed in"
    UNIT ||--o{ CARD : contains
    GRAMMAR_POINT ||--o{ UNIT : "taught in"
    STUDY_DAY ||--o{ ATTEMPT : "logs"
    CAPTURED_SENTENCE ||--o{ ATTEMPT : "dictated in"
    CAPTURED_SENTENCE {
        string id
        string text
        date capturedAt
        string source "Nicos Weg A1 · Folge 4–6"
    }
    CARD {
        string id
        string de
        string translationID
        string article
        string plural
        int frequencyRank
        string level
        bool verified
        string source "content | capture | mistake"
    }
    REVIEW_LOG {
        date date
        int rating
        double stability
        double difficulty
        date nextDue
    }
    STUDY_DAY {
        date date
        string day "yyyy-MM-dd, local"
        double formSeconds
        double inputSeconds
        double outputSeconds
        double fluencySeconds
        int xp "planned"
        bool streakCounted "planned"
    }
    ATTEMPT {
        string kind "dictation | pair | output | fluency"
        double score
    }
```

All SwiftData models follow CloudKit rules from day 1 (defaults everywhere, optional relationships, no unique constraints). Why: [0012](decisions/0012-local-swiftdata-cloudkit-ready.md).

## Testing layers

| Layer | Tool | Runs | Where |
|---|---|---|---|
| Logic | Swift Testing, `swift test` | every commit (pre-commit) | `WortwegCore/Tests` |
| App unit | Swift Testing in `wortwegTests` | every push (pre-push) | iPhone 17 simulator |
| UI | XCTest UI tests in `wortwegUITests` | every push (pre-push) | iPhone 17 simulator |
| Speech, haptics | manual | before tagging a milestone | real iPhone |

Commands: `scripts/test.sh fast` and `scripts/test.sh full`. Why: [0011](decisions/0011-git-workflow.md).
