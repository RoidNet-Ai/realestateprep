# AdMob blocker (verified 2026-12-17)

- AdMob account inventory read via CI (run 49981834011): 100 apps,
  474 units, NO app for com.roidnet.realestateprep.
- Create attempt via API (run 49981980958): apps.create returned
  403 PERMISSION_DENIED (Google limited access, known fleet blocker).
- All 5 formats are wired in code (banner above slim bottom bar,
  interstitial after results, app-open on return, native with real
  MediaView in lists labelled as ad, rewarded +10). Until the app and
  units are created in the AdMob console, committed ids are Google's
  public TEST ids: ads really load/show labelled as test ads, revenue
  is zero, and such a build must NOT be uploaded to a store.
- To finish: create Android + iOS apps named `realestateprep` in AdMob
  console with 5 units each (Banner, Interstitial, Rewarded, Native
  advanced, App open), then commit the real ids in
  lib/core/ads/ad_config.dart + android/gradle.properties
  (ADMOB_APP_ID_ANDROID) + iOS Info.plist, or inject via --dart-define.
