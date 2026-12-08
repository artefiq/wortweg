# 0046 · Order drills: full-size keys that fly onto one line per word

- **Status:** Accepted · 2026-12-09

## Context
In order drills ([0033](0033-theme-units-and-grammar.md)) the word tiles looked barely bigger than their text. The padding and 48 pt height sat outside the button, so the key face only wrapped the label. The sentence being built was plain text, so nothing showed where a tapped word would go.

## Decision
- Tiles are full keys: 20 pt text, 56 pt tall, the default key depth, padding inside the label.
- Above the bank is **one underline per word**. A tapped tile flies from the bank to the next empty line (`matchedGeometryEffect`, spring; ease-out with Reduce Motion). Tapping a placed tile sends it back. Closing punctuation appears once every line is filled.
- A tile that left the bank leaves a dashed outline of its size, so the other tiles never move.

## Why
- Big keys are easier to hit and match the rest of the app's physical buttons ([0021](0021-tactile-key-buttons.md)).
- The lines show the target before the first tap. Their count gives nothing away, because every tile is used.
