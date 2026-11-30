import 'package:realestateprep/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every locale defines every English key without EN fallback', () {
    final table = Strings.debugTable;
    final en = table['en']!;
    for (final code in table.keys) {
      final loc = table[code]!;
      final missing = en.keys.where((k) => !loc.containsKey(k)).toList();
      expect(missing, isEmpty, reason: '$code is missing keys');
      for (final k in en.keys) {
        expect(loc[k]!.trim(), isNotEmpty, reason: '$code:$k is empty');
        final ph = RegExp(r'\{(\w+)\}');
        expect(ph.allMatches(loc[k]!).map((m) => m.group(1)).toSet(),
            ph.allMatches(en[k]!).map((m) => m.group(1)).toSet(),
            reason: '$code:$k placeholders differ from en');
      }
    }
  });
}
