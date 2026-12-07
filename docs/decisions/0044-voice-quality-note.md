# 0044 · Settings says which German voice speaks

- **Status:** Accepted · 2026-12-08
- **Builds:** [0032](0032-voice-speed-and-background-audio.md)

## Context
On a real iPhone the speech sounded robotic. `Speaker` already picks the best installed de-DE voice ([0032](0032-voice-speed-and-background-audio.md)), but iOS only ships a basic compact voice. Enhanced and Premium voices have to be downloaded in the iPhone's Settings, and nothing in the app said so.

## Decision
Under "Kecepatan suara", Settings shows the voice's name and quality. When it is the basic voice, it says so and gives the path to download a Premium German voice: Pengaturan › Aksesibilitas › Konten Lisan › Suara › Jerman. The new voice is used after Wortweg is reopened.

## Why
It is the cheapest fix that actually works: free, offline, private, and much more natural. iOS has no public link that opens the voice download page, so the note gives the path as text.

## Alternatives dropped
| Option | Why dropped |
|---|---|
| Cloud TTS (neural voices) | Costs money, needs the network, and sends text to an online service. Revisit if Premium still sounds bad. |
| Recorded audio shipped with the app | Hundreds of MB for A1 alone. Every new card would need a recording. |
| A button to the app's own Settings page | That page has no voice options, so the button would mislead. |
