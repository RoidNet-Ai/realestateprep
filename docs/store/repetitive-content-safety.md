# Repetitive-content / spam safety (2026-12-17)

Why: six sibling exam apps looked too similar. Google Play repetitive
content policy and Apple Guideline 4.3 (spam) can reject look-alike
apps, so this app's store identity must show its own house-tour
concept, not only a generic exam name. Metadata and docs only in this
change; nothing was published to any store.

## Name and subtitle (before -> after)

- Play title EN: "Real Estate Exam Prep" (21/30) ->
  "House Tour: Real Estate Exam" (28/30). Keeps the real estate exam
  keyword, adds the house-tour identity.
- Apple name EN: same change (28/30). Subtitle EN:
  "License exam practice" (21/30) -> "Room-by-room license prep" (25/30).
- Arabic store metadata removed 2026-12-17: English only for this
  app (owner exception, docs/identity.md).
- Play short description EN (70/80): "Walk room by room through
  ownership, contracts, finance and exam math."
- Apple keywords EN were 108/100 characters, now within 100 and with
  no title-word repeats.

## Disclaimer (EN, Play + iOS descriptions)

EN full descriptions state, in simple language:
all questions are original practice questions, not official exam
questions; the app is not affiliated with or endorsed by any state
licensing authority (or state commission / exam vendor); real estate
and licensing law varies by state and changes over time, so check the
state regulator; not legal or financial advice. The EN text already
had honest limits; the exact "state licensing authority" wording and
the house-tour paragraph were added. App Review Notes (docs/store/app-review-notes.txt)
carry the same disclaimer plus a Distinctness (Guideline 4.3) section.

## Distinct assets verified in repo (2026-12-17, main f8a8aaa)

- Icon assets/icon/icon.png 1024x1024: ivory house, gold roof and
  golden key, arched door, emerald blueprint grid. Visually checked.
- Feature graphic fastlane/metadata/android/en-US/images/
  featureGraphic.png 1024x500: same identity, "Get the keys to your
  license", "294 questions - 7 rooms - 35% free". STALE as of 2026-12-19: the
  bank is 588 and the free share is not stated on store assets at all (2.3.7).
  Regenerate before submission.
- Screenshots store/screenshots/en/01.png to 07.png, 1290x2796 (App Store), and fastlane/metadata/android/en-US/images/phoneScreenshots/01.png to 07.png, 1080x1920 (Play), real
  release screens in emerald/gold frames with house-tour headlines
  ("Get the keys to your license", "Your house tour to exam day",
  "7 rooms, one for each section", "Every room has questions / 588 questions
  across 7 rooms").
  Visually checked; all 6 files have distinct hashes.

## Known asset gaps (not fixed here, metadata/docs only)

- Only 6 EN screenshots; no iPad set, no Apple header or search
  asset in repo. Play needs 8, Apple 10 per size plus header and
  search assets before submission. English only: no AR set needed.
- Feature graphic exists for en-US only and still says 294
  questions; it must say 588, and must not state the free share at all
  (Guideline 2.3.7). Regenerate with the new top bar / instant answer
  screens (Omar, musa #14).
- store/screenshots/README.md still calls the set a draft (test ad
  banner concern, AdMob app not created yet). Regenerate the full set
  after real AdMob ids land, before any store submission.
- In-app name is still "Real Estate Prep" (AppConfig appName and the
  strings table, guarded by test/template_leftover_test.dart). This
  change is metadata/docs only, so code was not touched; aligning the
  in-app name with "House Tour" is a separate code change for
  Muhammad's APK test build if he wants it.

## Submission gate

No store publish before Muhammad tests the APK. When he orders
upload, use these names/descriptions, fill the asset gaps above, and
keep the disclaimer and review-notes distinctness text as written.
