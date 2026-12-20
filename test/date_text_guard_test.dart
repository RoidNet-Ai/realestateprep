import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:realestateprep/core/l10n/dates.dart';

/// A date a person reads goes through the app's formatter. A field sliced with
/// substring is the machine form, and it belongs in keys and storage, not in a
/// row someone scrolls.
void main() {
  test('readableIsoDate formats the machine form', () {
    expect(readableIsoDate('2026-12-18T07:00:00.000'), '18 Dec 2026');
    expect(readableIsoDate('2026-01-05'), '5 Jan 2026');
  });

  test('no screen slices a date field into the machine form', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        final slicesADate = RegExp(r'[dD]ate\w*\.substring\(0,\s*10\)').hasMatch(line) ||
            RegExp(r'[dD]ate\w*\.split\(.T.\)').hasMatch(line);
        if (slicesADate) offenders.add('${f.path}:${i + 1}  ${line.trim()}');
      }
    }
    expect(offenders, isEmpty,
        reason: 'use readableIsoDate:\n${offenders.join('\n')}');
  });
}
