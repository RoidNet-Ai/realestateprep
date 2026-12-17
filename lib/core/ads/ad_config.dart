import 'package:flutter/foundation.dart';

/// AdMob identifiers for all 5 formats.
///
/// BLOCKER (verified 2026-12-17): this app does not exist in the AdMob
/// account yet and the AdMob API create call returns 403
/// PERMISSION_DENIED (Google limited access), so no real app/unit ids
/// exist to commit. Until the app and its 5 units per platform are
/// created in the AdMob console, the committed ids are Google's public
/// TEST ids, so every format really loads and shows (labelled test ads)
/// on the emulator and on Muhammad's test device, with zero revenue.
/// Real ids can be injected at build time with --dart-define
/// (ADMOB_BANNER_ANDROID etc.) or committed here once created; the
/// store build must not ship test ids. See docs/admob-blocker.md.
class AdConfig {
  AdConfig._();

  // Google's public test app ids.
  static const String androidAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String iosAppId = 'ca-app-pub-3940256099942544~1458002511';

  static const String _bannerAndroid = String.fromEnvironment(
      'ADMOB_BANNER_ANDROID',
      defaultValue: 'ca-app-pub-3940256099942544/6300978111');
  static const String _bannerIos = String.fromEnvironment('ADMOB_BANNER_IOS',
      defaultValue: 'ca-app-pub-3940256099942544/2934735716');
  static const String _interstitialAndroid = String.fromEnvironment(
      'ADMOB_INTERSTITIAL_ANDROID',
      defaultValue: 'ca-app-pub-3940256099942544/1033173712');
  static const String _interstitialIos = String.fromEnvironment(
      'ADMOB_INTERSTITIAL_IOS',
      defaultValue: 'ca-app-pub-3940256099942544/4411468910');
  static const String _rewardedAndroid = String.fromEnvironment(
      'ADMOB_REWARDED_ANDROID',
      defaultValue: 'ca-app-pub-3940256099942544/5224354917');
  static const String _rewardedIos = String.fromEnvironment(
      'ADMOB_REWARDED_IOS',
      defaultValue: 'ca-app-pub-3940256099942544/1712485313');
  static const String _appOpenAndroid = String.fromEnvironment(
      'ADMOB_APP_OPEN_ANDROID',
      defaultValue: 'ca-app-pub-3940256099942544/9257395921');
  static const String _appOpenIos = String.fromEnvironment(
      'ADMOB_APP_OPEN_IOS',
      defaultValue: 'ca-app-pub-3940256099942544/5575463023');
  static const String _nativeAndroid = String.fromEnvironment(
      'ADMOB_NATIVE_ANDROID',
      defaultValue: 'ca-app-pub-3940256099942544/2247696110');
  static const String _nativeIos = String.fromEnvironment('ADMOB_NATIVE_IOS',
      defaultValue: 'ca-app-pub-3940256099942544/3986624511');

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

  /// Every format has an id (test ids until the AdMob app exists), so the
  /// ads path always runs and each format can be proven on a device.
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
