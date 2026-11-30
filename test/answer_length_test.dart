import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('correct answer is the longest option in at most 40% of questions (ties are not counted)', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/questions/manifest.json'),
    ) as Map<String, dynamic>;
    var total = 0;
    var longest = 0;
    for (final c in manifest['categories'] as List<dynamic>) {
      final id = (c as Map<String, dynamic>)['id'] as String;
      final j = jsonDecode(
        await rootBundle.loadString('assets/questions/$id.json'),
      ) as Map<String, dynamic>;
      for (final e in j['questions'] as List<dynamic>) {
        final q = e as Map<String, dynamic>;
        final lens = (q['choices'] as List<dynamic>)
            .map((x) => (x as String).length)
            .toList();
        final best = lens[q['answer'] as int];
        final max = lens.reduce((a, b) => a > b ? a : b);
        total++;
        if (best == max && lens.where((x) => x == max).length == 1) longest++;
      }
    }
    expect(
      longest / total,
      lessThanOrEqualTo(0.40),
      reason: '$longest of $total correct answers are the longest option',
    );
  });
}
