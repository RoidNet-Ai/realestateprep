# Store screenshots (draft, 2026-12-17)

Framed from real release-build emulator screens with centered headlines.
NOT final: the banner shows a Google Test Ad because the AdMob app does
not exist yet on 2026-12-17 (docs/admob-blocker-history.md). Regenerate the full set
(Play 8 + feature graphic, Apple 10/size + header + search,
English only, phone + iPad; show the clear top bar and the
instant correct/wrong explanation, 588 questions) after real AdMob ids land, in Omar/skills
style, before any store submission.

2026-12-26: the AdMob blocker behind this draft is closed in code - the app has
its own AdMob app and units, pinned 2026-12-18 in lib/core/ads/ad_config.dart,
android/gradle.properties and ios/Flutter/AdMob.xcconfig. The five panels here
predate that and still show the test ad, so they remain a draft. The regenerate
step above is now unblocked and its contract is store/art_contract.md, whose
gate is store/check_ads_ready.py.
