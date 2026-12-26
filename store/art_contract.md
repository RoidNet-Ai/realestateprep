# Store art contract (realestateprep)

Status: **contract only, no composer yet.** Dated 2026-12-26.

The five panels in `store/screenshots/en/` are a draft. They were framed from
release-build emulator screens on 2026-12-17, before this app had its own AdMob
app, and the ad slot at the foot of every card is therefore a Google test ad
(`store/screenshots/README.md`, `docs/admob-blocker-history.md`). The repo says to
regenerate the whole set once real ad ids exist, and the ids have since landed
(`lib/core/ads/ad_config.dart`, pinned 2026-12-18). So the set is due to be
redone, and a composer written against the draft would automate art that is
already scheduled to change. This file is the part that survives that change.

## What the composer must produce

Per `store/screenshots/README.md`:

- Play: 8 phone frames plus the feature graphic.
- Apple: 10 frames per size, plus the App Store header and search art.
- English only, like the licence exam itself. Phone and iPad.
- Every frame must show the clear top bar and the instant correct/wrong
  explanation; 588 questions is a claim the art may make.

The composer writes the frame directory and the manifest. The manifest is never
written by hand.

## Why there is no composer yet

The panels need a release-build emulator capture with real ads on screen, and that
needs a device. Until one exists there is nothing for a composer to draw from, so
its absence here is the agreed stopping point, not an oversight.

## Inputs

- **Release-build emulator captures**, not widget-test goldens. The draft's cards
  are real app screens from a release build; a golden renders the widget tree
  without a device and is the wrong input for a card that is meant to look like
  a phone.
- One capture per card, named for the screen it shows, at a size whose aspect
  the composer can fit without rescaling artefacts.
- The capture must come from a build whose ad ids are real. See the refuse
  conditions.

## Layout, measured from the draft (1080x1920, panel 01)

These are the draft's numbers. They are recorded so a redesign starts from what
exists, not so the composer reproduces them.

- Canvas: emerald `#063B2E` (6,59,46), with a 1px blueprint grid at `#105040`
  (16,80,64).
- Headline: ivory, bold, centred, upper area; the draft's first line sits around
  y 75-258 for a two-line headline.
- Gold rule under the headline: `#C9A227` (201,162,39), roughly 225px wide and
  16px tall, centred, above the card.
- Card: rounded top corners, gold border about 14px, ivory interior `#F7F1E3`
  (247,241,227); the draft's card spans x 147-930 and starts at y 333, and its
  bottom runs off the canvas edge.
- Ad slot: a solid gold block at the foot of the card, full card width, y
  1722-1919 (198px) in the draft, flush to the canvas bottom. This is the block
  that must never contain a test ad.

## Headlines, transcribed from the shipped draft

| panel | headline |
| --- | --- |
| 01 | Get the keys to your license |
| 02 | Your house tour to exam day |
| 03 | 7 rooms, one for each section |
| 04 | Every answer explained + source |
| 05 | Every room has questions / 588 questions across 7 rooms (two lines, smaller) |

Transcription is recovery, not invention: these are the words that are live in
the repo's shipped set. A redesign may replace them; it may not change them
silently.

## Refuse conditions

The composer **refuses to run**, with a non-zero exit and the reason printed,
when any of these holds:

1. Any ad id it would build with is a Google test id
   (`ca-app-pub-3940256099942544…`), in `lib/core/ads/ad_config.dart`,
   `android/gradle.properties`, `ios/Flutter/AdMob.xcconfig` or
   `ios/Runner/Info.plist`, or passed in through an `ADMOB_*` dart-define.
   `store/check_ads_ready.py` is the check; the composer calls it first.
2. An input capture carries the Flutter debug banner.
3. An input capture's dimensions differ from the declared input size, or the
   capture's ad slot is a test-ad block.
4. The frame list and the locale list disagree, or the manifest would be
   incomplete.

A test ad on a store screenshot is worse than a thin set: it tells a shopper the
app is unfinished, and it is a policy problem as well as a quality one. The gate
is a condition, not a note, because a note is what gets rebuilt wrong.

## Open questions for the app owner

- Which frame order and which eight screens, once the redesign is settled.
- Whether the ad slot stays in the art at all. A store screenshot that shows an
  ad is honest, but a Pro-sells-no-ads app may prefer frames that do not.
- iPad: the draft has none.
