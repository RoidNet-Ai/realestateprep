# How the capture harness loads fonts

The store frames come from `test/screenshot_test.dart`, run as:

    flutter test test/screenshot_test.dart --update-goldens

Goldens land in `test/screenshots/<lang>/` (phone, 1170x2532 at 3x) and
`test/screenshots/<lang>/ipad/` (2048x2732 at 2x, `SHOT_SIZE=ipad`).

## What the harness loads

- `Roboto` from `test/fonts/Roboto-Regular.ttf`, `-Medium.ttf`, `-Bold.ttf`.
  They are committed, so a missing file is a hard error, not a silent skip.
- `MaterialIcons` from
  `$FLUTTER_ROOT/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf`.

`flutter test` sets `FLUTTER_ROOT` itself. A run outside `flutter test`, or
with a moved SDK, leaves it unset.

## Where it used to fail silently

Until 2026-12-20 the icon load was wrapped in `if (icons.existsSync())`. When
the path was wrong nothing was reported: the run stayed green and every icon in
the frames was a solid box. That is a skip pretending to be a load.

The guard is gone, dropped in the commit that re-shot the five frames after the
citation row changed. A missing font now throws
`StateError('MaterialIcons font not found under FLUTTER_ROOT: ...')`, and the
path comes from the `FLUTTER_ROOT` of the SDK running the test rather than one
machine's `/tmp`. A frame set that cannot draw its icons should not be green,
and now it cannot be.

If frames ever look right in text and wrong in icons, check that path first.

## What it does check

`_expectRealFont` walks every `Text` in the tree and fails the run if any of
them resolves to a font family other than `Roboto`, which is the test
renderer's solid-block font. Text styles the theme sets without a family (app
bar title, button labels) are the usual way a screen slips past that, so
`_storeTheme` pins the family on those too.

## The state it captures

`pro_cached: false` - the free tier, which is what a reader has before paying.
A frame that shows a paid screen promises something the buyer cannot reach
without paying.
