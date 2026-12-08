# 0051 · The next unit on Home

- **Status:** Proposed · 2026-12-09 (layout to be chosen from screenshots)
- **Changes:** [0004](0004-home-screen.md), [0035](0035-weekly-recap-and-map.md)

## Context
Grammar drills, shadowing and free writing live inside the theme units, and units were reachable only through the small map icon. The learner did not find them and read them as hidden.

## Decision
Home shows the **next unit**: the first A1 unit whose grammar is not mastered (the last one once all are). Two layouts are built to compare:

- **b · one key** (default): "Unit 1 · Grundlagen / sein & haben →" opens the unit.
- **c · three keys** (`-homeVariant keys`, debug only): Latihan, Shadowing and Tulis bebas for that unit, side by side.

The losing layout and the debug flag are removed once the learner picks.

## Trade-off seen in the screenshots
Three keys take a taller row, so the headline "Karten warten." no longer fits and shrinks to "Karten…". One key keeps the headline whole.
