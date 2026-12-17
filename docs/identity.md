# Identity (v1.3.0, 2026-12-17)

Muhammad flagged that the six new apps looked like one template and feared
store penalties for similarity. This app now has its own identity, not a
recolor:

- Concept: a house tour. Home is a property listing, sections are rooms,
  free questions are open doors, locked ones are locked doors, the
  rewarded ad is a golden key, Pro is the key handover, progress is
  "how close is closing day?".
- Palette (hand-picked, no seeded scheme): deep emerald #063B2E,
  emerald #0A5C44, gold #C9A227 / #E3B341, ivory #F7F1E3.
- Shapes: deed cards (two generous corners, two tight), arched-door
  shortcut tiles, gold price-tag chips, letter key-tags on answers.
- Artwork: original programmatic drawing in
  lib/core/widgets/house_art.dart (blueprint floor plan with door swings,
  per-room house facades with different roofs/doors/windows, golden key).
  No stock images. Icon redrawn to match: emerald blueprint grid, ivory
  house, gold roof and key, arched door.
- Navigation: Tour (key) / Rooms (door) / Exam (closing) / Review /
  Settings. Onboarding progress is a row of keys filling in; paywall and
  discount are the key handover over a blueprint plan.
- Rules unchanged: 35% free per section capped at 100, rewarded +10
  visible before exhaustion, 5 ad formats, banner above slim bar
  collapsing when unfilled, Pro removes ads, paywall close -> real
  discount -> home, Latin digits, WhatsApp button only, simple language.

## Store identity (2026-12-17)

"House Tour: Real Estate Exam" (28/30) with subtitle "Room-by-room
license prep" (25/30). Play short description and both full
descriptions (EN only, Play + iOS) say the same: rooms, open/locked
doors, golden key, plus the disclaimer - original questions only, not
official questions, not affiliated with any state licensing
authority, state law varies. Evidence and asset gaps:
docs/store/repetitive-content-safety.md.

## English-only exception (Muhammad, 2026-12-17)

This app is English only, as an explicit exception to the usual
EN/AR rule: Muhammad said the Arabic had problems and is not needed
here, because the license exam itself is in English. Arabic was
removed from the UI, onboarding, settings, store metadata, store
images and dashboard page for this app only. A stored 'ar' language
choice from an older build is ignored safely (the app always opens
in English) and user progress/bookmarks are untouched. English
strings live in lib/core/l10n/strings.dart mirrored by
lib/l10n/app_en.arb, kept in sync by test/strings_test.dart.
