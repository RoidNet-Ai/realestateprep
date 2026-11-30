import 'dart:convert';

import 'package:realestateprep/core/l10n/strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no locale carries text from another app', () {
    final table = Strings.debugTable;
    final forbidden = RegExp(r'\b(CDL|FMCSA|NCLEX|DANB|ARRT|ASE|TEAS|HESI|ATI|NREMT|EMT)\b');
    for (final code in table.keys) {
      expect(table[code]!['appName'], 'Real Estate Prep', reason: '$code appName');
      table[code]!.forEach((k, v) {
        expect(
          forbidden.hasMatch(v),
          isFalse,
          reason: '$code:$k mentions another app',
        );
        expect(
          k.startsWith('cat_assessment'),
          isFalse,
          reason: '$code:$k is a leftover key',
        );
      });
    }
  });

  test('category names exist in every locale and match the manifest', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/questions/manifest.json'),
    ) as Map<String, dynamic>;
    final ids = (manifest['categories'] as List<dynamic>)
        .map((c) => (c as Map<String, dynamic>)['id'] as String)
        .toSet();
    final table = Strings.debugTable;
    for (final code in table.keys) {
      final keys = table[code]!.keys
          .where((k) => k.startsWith('cat_'))
          .map((k) => k.substring(4))
          .toSet();
      expect(keys, ids, reason: '$code cat_ keys differ from the manifest');
    }
  });
}
