# Identity (v1.2.0, 2026-12-17)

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

Store name carries the concept, not only the generic keyword:
"House Tour: Real Estate Exam" (28/30) with subtitle "Room-by-room
license prep" (25/30); Arabic "جولة البيت: امتحان العقارات" (27/30)
with subtitle "غرفة بعد غرفة نحو الرخصة" (24/30). Play short
descriptions and both full descriptions (EN + AR, Play + iOS) say the
same: rooms, open/locked doors, golden key, plus the disclaimer -
original questions only, not official questions, not affiliated with
any state licensing authority, state law varies. Evidence and asset
gaps: docs/store/repetitive-content-safety.md.
