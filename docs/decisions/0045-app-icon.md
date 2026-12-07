# 0045 · The app icon: a W that turns into an arrow

- **Status:** Accepted · 2026-12-08

## Context
The app had no icon, so iOS showed a blank grid.

## Decision
The user's logo is the icon. It is a near-black W on yellow whose last stroke turns into an arrow pointing up and to the right, with a yellow drop shadow like the app's physical keys. Three dots in blue, red and green sit above it.
- The source is kept at `design/logo.webp`.
- `wortweg/Assets.xcassets/AppIcon.appiconset` holds one 1024×1024 PNG with no alpha. Xcode makes every size from it.
- The app target sets `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`.

## Why
The W is the name, *Wortweg* ("word path"), and the arrow is the path up from A1 to C1. The shadow matches the key buttons in the app.

## Later
- Dark and tinted variants, or a layered Icon Composer `.icon` for the iOS 27 glass look. Both need the logo as separate layers (W, shadow, dots), not one flat image.
