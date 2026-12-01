// Every manifest category must have a localised title (cat_<id>) in every
// locale table, so a new bank never renders its English title in the
// Arabic UI. Generated check, keep in sync with assets/questions/manifest.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:realestateprep/core/l10n/strings.dart';

void main() {
  test('every manifest category has a title in every locale', () {
    final manifest = jsonDecode(
      File('assets/questions/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final cats = (manifest['categories'] as List).cast<Map<String, dynamic>>();
    expect(cats, isNotEmpty);
    final table = Strings.debugTable;
    for (final entry in table.entries) {
      for (final c in cats) {
        final key = 'cat_${c['id']}';
        expect(entry.value.containsKey(key), true,
            reason: "locale '${entry.key}' lacks '$key'");
        expect(entry.value[key]!.trim(), isNotEmpty);
      }
    }
  });
}
