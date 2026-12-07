# Design and motion principles

The rules every Wortweg screen is judged against. Written after the first style round was rejected ([0019](decisions/0019-design-exploration-process.md)).

## Lessons from round 1

| What went wrong | Rule now |
|---|---|
| Three "options" were one layout in three colour schemes | Options differ in **idea, layout and motion**, not just colour |
| A generic dashboard (chips, stat tiles, button) | Start from **one idea taken from the subject** (German, learning, the path to C1) |
| Static pictures for an app whose point is feel | Directions are shown as **live prototypes you can touch** |
| Painted a fake iOS keyboard | Never draw system chrome (status bar, keyboard); the real one sits on top |

## UX principles

| Principle | What it means here |
|---|---|
| **One idea per screen** | Each screen does one job; the home screen's job is to start learning |
| **Fitts's law** | The thing you do most (start, answer, next) is the biggest target and sits within thumb reach in the bottom third |
| **Hick's law** | At most two choices during a run (Bisa / Lagi). No menus mid-session |
| **Doherty threshold** | Every touch gets a visible response within 100 ms; nothing waits more than 400 ms |
| **Feedback, then forward** | Show right/wrong and the correct answer at once, then move on by itself |
| **Peak-end rule** | The reward beat at the end of each sprint is the most polished moment, because it is what you remember |
| **Recognition over recall, except for German** | The UI is obvious; the German is never given away (no tiles, see [0005](decisions/0005-answer-modes.md)) |
| **Honest rewards** | XP and combos come only from real practice ([plan §6.3](learning-plan.md#63-the-juicy-layer-addictive-without-sacrificing-learning)) |

## Visual principles

- **Idea first.** Each direction borrows from something real: a deck of cards, a train line and departure board, a beat.
- **Colour carries meaning, not decoration.** Example: article colours (der / die / das) so gender becomes visual memory. A colour that means nothing is removed.
- **Commit.** One dominant colour, one supporting, one sharp accent. No timid pale grounds with a single accent.
- **Type does the work.** Four sizes at most per screen; the German word is always the largest thing on a card.
- **Spacing** only from the scale (4 · 8 · 16 · 24 · 32 · 48 · 64), see [design-system.md](design-system.md).
- **Avoid machine-made tropes:** purple gradients, emoji icons, tiny tracked capital labels, cards with a coloured left border, everything centred.

## Motion principles

| Principle | Rule |
|---|---|
| **Motion explains** | Every animation answers "where did this come from / where did it go?" (a card flies to the side you chose; the train moves one stop per right answer) |
| **Follow the finger** | During a drag the element is glued to the finger 1:1; the result is decided while dragging, not after |
| **Springs, not durations** | Anything the finger releases uses a spring and keeps its velocity. Stiffness ~340, damping ~26 as a start; SwiftUI `.spring(response: 0.35, dampingFraction: 0.75)` |
| **Interruptible** | Any animation can be grabbed or cancelled mid-way; nothing blocks input |
| **Timing budget** | Press feedback 100–150 ms · small state change 200–300 ms · screen change 300–450 ms · celebration up to 900 ms |
| **Ease out for arrivals, ease in for exits** | Things arriving slow down into place; things leaving speed up |
| **Overshoot only for joy** | A little bounce on rewards (combo, XP, card graduating); none on errors |
| **One hero motion per moment** | Combo flood, departure board or card deal: one at a time, never stacked |
| **Haptics match motion** | A haptic fires on the same frame as the visual event it belongs to (see the catalogue in [design-system.md](design-system.md)) |
| **Reduced motion** | With *Reduce Motion* on, springs become cross-fades and floods become instant colour changes; nothing is lost |

## The three directions (round 2)

Live: `design/prototypes/motion-study.html` (open it in a browser).

| Direction | Idea | Hero motion | Main trade-off |
|---|---|---|---|
| **Stapel** (the deck) | A physical card deck; colour = article | Drag, tilt and fling with a threshold snap; the next card rises from the stack | Most tactile; least sense of long-term journey |
| **Linie** (the line) | A1 → C1 as one train line; units are stations | Departure-board letters flip into the correct answer; the train advances per right answer | Strongest progress story; typing-heavy, so slower per card |
| **Puls** (the pulse) | Full-screen colour and giant type, like a rhythm game | Colour floods from your tap on each combo; letters slam in | Most energetic and addictive; loud, may tire in 90-minute days |

These can be mixed: for example, Stapel's card interaction inside Linie's journey.
