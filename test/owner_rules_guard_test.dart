import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Owner rules guard: Latin digits only, no Turkish number, no phone
/// number shown as text, correct WhatsApp development message.
void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('no Arabic-Indic digits in lib', () {
    final bad = RegExp(r'[٠-٩]');
    for (final f in libFiles) {
      expect(bad.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('no Turkish number and no displayed phone number in lib', () {
    for (final f in libFiles) {
      final s = f.readAsStringSync();
      expect(s.contains('90551'), isFalse, reason: f.path);
      expect(s.contains('contactPhone'), isFalse, reason: f.path);
    }
  });

  test('WhatsApp message is the development-intent wording', () {
    final s = File('lib/core/config/app_config.dart').readAsStringSync();
    // English only in this app (owner exception 2026-12-17).
    expect(s.contains('I am coming from'), isTrue);
    expect(s.contains('custom app development services'), isTrue);
  });

  test('all 5 ad formats are wired and native uses MediaView', () {
    final ads = File('lib/core/ads/ad_config.dart').readAsStringSync();
    for (final k in [
      'bannerUnitId',
      'interstitialUnitId',
      'rewardedUnitId',
      'appOpenUnitId',
      'nativeUnitId',
    ]) {
      expect(ads.contains(k), isTrue, reason: k);
    }
    final factory = File(
            'android/app/src/main/kotlin/com/roidnet/realestateprep/ListTileNativeAdFactory.kt')
        .readAsStringSync();
    expect(factory.contains('MediaView'), isTrue);
    expect(factory.contains('mediaView = mediaView'), isTrue);
    expect(factory.contains('mediaContent'), isTrue);
  });

  test('R8 keeps WorkManager/Room reflective classes', () {
    final proguard = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(proguard.contains('androidx.work'), isTrue);
    expect(proguard.contains('androidx.room'), isTrue);
  });
}
