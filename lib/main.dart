import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads_init.dart';
import 'core/ads/fullscreen_ads.dart';
import 'core/ads/rewarded_ad.dart';
import 'core/config/app_config.dart';
import 'core/reminders/reminders.dart';
import 'core/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Capture-only: hide the system bars so a store frame is the app and nothing
  // else. Off unless the capture lane passes --dart-define=CAPTURE_BARS=true,
  // and compiled out of release builds, so a shipped app behaves exactly as if
  // this were absent.
  if (!kReleaseMode && const bool.fromEnvironment('CAPTURE_BARS')) {
    // edgeToEdge first: without it the Flutter view is laid out below the
    // status bar inset, and hiding the bar leaves that inset black at the top
    // of the frame (149px at this density in the first profile run).
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  final prefs = await SharedPreferences.getInstance();

  // Smart review prompt: on the 2nd open, 3 seconds after launch.
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  if (opens == 2) {
    Future.delayed(const Duration(seconds: 3), () async {
      try {
        final r = InAppReview.instance;
        if (await r.isAvailable()) await r.requestReview();
      } catch (_) {
        // Review prompt is best-effort only.
      }
    });
  }

  // Re-apply the opt-in study reminder (follows time-zone changes). Best effort.
  try {
    await Reminders.refresh(prefs);
  } catch (_) {}

  // Consent and the ads SDK run beside the first frame, never in front
  // of it. AdsInit.start awaits every step and never throws.
  if (AppConfig.adsEnabled) {
    unawaited(AdsInit.start());
    FullScreenAds.start();
  }

  // Debug-only ad proof for emulator runs: seed flutter.debug_ad_test
  // with interstitial|appopen|rewarded. Release builds never read it.
  if (kDebugMode) {
    final adTest = prefs.getString('debug_ad_test');
    if (adTest != null) {
      AdsInit.whenReady().then((_) async {
        await Future.delayed(const Duration(seconds: 6));
        switch (adTest) {
          case 'interstitial':
            for (var i = 0; i < 12; i++) {
              FullScreenAds.maybeShowInterstitial(force: true);
              await Future.delayed(const Duration(seconds: 5));
            }
          case 'appopen':
            for (var i = 0; i < 12; i++) {
              FullScreenAds.debugShowAppOpen();
              await Future.delayed(const Duration(seconds: 5));
            }
          case 'rewarded':
            await RewardedAds.show();
        }
      });
    }
  }

  runApp(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: const RealEstatePrepApp(),
  ));
}
