import 'dart:io';

import 'package:realestateprep/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The app shows banner ads, so no text may suggest otherwise.
  final claim = RegExp(
    r'ad[- ]?free|without ads|no ads|(remove|removes|removing|hide|hides|block|blocks) (the )?(ads|banner)|'
    r'quitar anuncios|sin anuncios|sin publicidad|بدون إعلانات|إزالة الإعلانات|بلا إعلانات|'
    r'reklams[ıi]z|reklamlar[ıi] kald[ıi]r|विज्ञापन[- ]मुक्त|बिना विज्ञापन|विज्ञापन हटा',
    caseSensitive: false,
  );

  test('no locale string claims the app is ad-free', () {
    Strings.debugTable.forEach((code, table) {
      table.forEach((k, v) {
        expect(claim.hasMatch(v), isFalse, reason: '$code:$k');
      });
    });
  });

  test('store listing and README make no ad-free claim', () {
    final files = <File>[
      ...Directory('fastlane')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.txt')),
      ...Directory('.')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().contains('readme')),
    ];
    expect(files, isNotEmpty);
    for (final f in files) {
      expect(claim.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}
