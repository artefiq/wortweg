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
        Sprint["Sprint builder"]
        Rate["New-card rule"]
        Parser["Content parser"]
        Tokens["Design tokens<br/>Spacing"]
    end
    Content[("Content/a1/*.json")]
    Views --> Feel & Audio & Store
    Views --> Sprint & Checker & Diff & Tokens
    Sprint --> FSRS & Rate
    Store --> Parser --> Content
```

Rule: anything that decides *what* or *whether* (scheduling, grading, ordering) lives in `WortwegCore` and is unit-tested. The app only decides *how it looks and feels*. Why: [0013](decisions/0013-core-logic-in-local-package.md).

## Data model (draft)

```mermaid
erDiagram
    CARD ||--o{ REVIEW_LOG : "reviewed in"
    UNIT ||--o{ CARD : contains
    GRAMMAR_POINT ||--o{ UNIT : "taught in"
    STUDY_DAY ||--o{ ATTEMPT : "logs"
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
        int minutesForm
        int minutesInput
        int minutesOutput
        int minutesFluency
        int xp
        bool streakCounted
    }
    ATTEMPT {
        string type "dictation | pair | typing"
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
