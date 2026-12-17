import 'dart:convert';
import 'dart:io';

import 'package:realestateprep/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English only: one locale, ARB mirror in sync', () {
    final table = Strings.debugTable;
    expect(table.keys, ['en']);
    final en = table['en']!;
    for (final k in en.keys) {
      expect(en[k]!.trim(), isNotEmpty, reason: 'en:$k is empty');
    }
    final arb = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
        as Map<String, dynamic>;
    expect(arb['@@locale'], 'en');
    final arbKeys = arb.keys.where((k) => !k.startsWith('@')).toSet();
    expect(arbKeys, en.keys.toSet(), reason: 'ARB keys differ from strings');
    for (final k in en.keys) {
      expect(arb[k], en[k], reason: 'ARB value differs for $k');
    }
  });
}
