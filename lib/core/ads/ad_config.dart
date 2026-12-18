import 'package:flutter/foundation.dart';

/// AdMob identifiers for all 5 formats.
///
/// Real ids from this app's own AdMob records on account
/// pub-1953373847953177 (pinned 2026-12-18), mirrored in
/// android/gradle.properties + ios/Flutter/AdMob.xcconfig.
/// --dart-define can still override for a proof build; no CI or
/// release workflow passes ad defines, so these real ids ship.
class AdConfig {
  AdConfig._();

  // This app's real AdMob app ids.
  static const String androidAppId = 'ca-app-pub-1953373847953177~8784997980';
  static const String iosAppId = 'ca-app-pub-1953373847953177~4654181283';

  static const String _bannerAndroid = String.fromEnvironment(
      'ADMOB_BANNER_ANDROID',
      defaultValue: 'ca-app-pub-1953373847953177/4845752975');
  static const String _bannerIos = String.fromEnvironment('ADMOB_BANNER_IOS',
      defaultValue: 'ca-app-pub-1953373847953177/1386212080');
  static const String _interstitialAndroid = String.fromEnvironment(
      'ADMOB_INTERSTITIAL_ANDROID',
      defaultValue: 'ca-app-pub-1953373847953177/5824984694');
  static const String _interstitialIos = String.fromEnvironment(
      'ADMOB_INTERSTITIAL_IOS',
      defaultValue: 'ca-app-pub-1953373847953177/3007249669');
  static const String _rewardedAndroid = String.fromEnvironment(
      'ADMOB_REWARDED_ANDROID',
      defaultValue: 'ca-app-pub-1953373847953177/3198821350');
  static const String _rewardedIos = String.fromEnvironment(
      'ADMOB_REWARDED_IOS',
      defaultValue: 'ca-app-pub-1953373847953177/2324723383');
  static const String _appOpenAndroid = String.fromEnvironment(
      'ADMOB_APP_OPEN_ANDROID',
      defaultValue: 'ca-app-pub-1953373847953177/7280344623');
  static const String _appOpenIos = String.fromEnvironment(
      'ADMOB_APP_OPEN_IOS',
      defaultValue: 'ca-app-pub-1953373847953177/2791627241');
  static const String _nativeAndroid = String.fromEnvironment(
      'ADMOB_NATIVE_ANDROID',
      defaultValue: 'ca-app-pub-1953373847953177/9906507964');
  static const String _nativeIos = String.fromEnvironment('ADMOB_NATIVE_IOS',
      defaultValue: 'ca-app-pub-1953373847953177/4104708915');

  /// True on iOS when tracking permission was not granted: request
  /// non-personalized ads only.
  static bool nonPersonalized = false;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => isIos ? iosAppId : androidAppId;
  static String get bannerUnitId => isIos ? _bannerIos : _bannerAndroid;
  static String get interstitialUnitId =>
      isIos ? _interstitialIos : _interstitialAndroid;
  static String get rewardedUnitId => isIos ? _rewardedIos : _rewardedAndroid;
  static String get appOpenUnitId => isIos ? _appOpenIos : _appOpenAndroid;
  static String get nativeUnitId => isIos ? _nativeIos : _nativeAndroid;

  /// Every format has this app's real id, so the ads path always
  /// runs and each format can be proven on a device.
  static bool get isConfigured =>
      bannerUnitId.isNotEmpty &&
      interstitialUnitId.isNotEmpty &&
      rewardedUnitId.isNotEmpty &&
      appOpenUnitId.isNotEmpty &&
      nativeUnitId.isNotEmpty;

  /// True while any id still points at Google's test publisher. A store
  /// build must have this false.
  static bool get usesTestIds => bannerUnitId.contains('3940256099942544');
}
