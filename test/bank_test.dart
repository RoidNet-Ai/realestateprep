import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bank: 294 questions, valid shape, unique ids', () {
    final manifest =
        jsonDecode(File('assets/questions/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    var total = 0;
    final ids = <String>{};
    for (final c in manifest['categories'] as List<dynamic>) {
      final id = (c as Map<String, dynamic>)['id'] as String;
      final data =
          jsonDecode(File('assets/questions/$id.json').readAsStringSync())
              as Map<String, dynamic>;
      for (final e in data['questions'] as List<dynamic>) {
        final q = e as Map<String, dynamic>;
        total++;
        expect(ids.add(q['id'] as String), isTrue, reason: '${q['id']}');
        expect((q['choices'] as List<dynamic>).length, 4);
        expect(q['answer'] as int, inInclusiveRange(0, 3));
        expect((q['explanation'] as String).length, greaterThanOrEqualTo(20));
        expect((q['source'] as String).isNotEmpty, isTrue);
      }
    }
    expect(total, 294);
  });
}
