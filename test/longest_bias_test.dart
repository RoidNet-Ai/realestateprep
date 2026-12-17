// Guards against longest-answer bias, in both directions.
//
// A learner can game a bank by always picking the longest option, so the
// correct choice must not be the longest one in a large share of questions.
// The same bias runs the other way: if the correct choice is almost never the
// longest, "pick the shortest" wins instead. So the measured rate has to sit
// inside a band, not merely under a ceiling, and one padded key has to fail on
// its own rather than hide inside a bank average.
//
// The numbers, from the Dec 17 2026 measurement of this bank:
//   10 characters - per question, when the correct option is the longest, it
//     may not exceed the longest distractor by more than this. Ten characters
//     is about two words: past that the key reads as "the detailed one" before
//     it is read. This is the rule the Dec 17 2026 pass applied, which
//     lengthened every distractor that left a wider gap.
//   25% ceiling - the bank-wide target is 28%, because a key that is the
//     longest option in a third of a bank is the tell; 25% sits three points
//     under it, so a drift back toward a third fails here before it reaches
//     the target.
//   4% floor - below that the longest option is almost never the key, which is
//     the same tell inverted.
//   35% per file - one category may not carry the tell while the bank average
//     hides it; the cap is looser than the bank-wide one because a 15-item file
//     moves in 6.7-point steps.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const int _maxKeyExcess = 10;
const double _ceiling = 0.25;
const double _floor = 0.04;
const double _perFileCeiling = 0.35;

String _pct(double v) => '${(v * 100).toStringAsFixed(1)}%';

void main() {
  test('no padded key, and the correct choice is the longest option in 4-25%',
      () {
    final dir = Directory('assets/questions');
    expect(dir.existsSync(), true, reason: 'assets/questions must exist');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.json') && !f.path.endsWith('manifest.json'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(files, isNotEmpty);
    var total = 0;
    var longest = 0;
    final perFile = <String, String>{};
    for (final f in files) {
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final qs = (d['questions'] as List).cast<Map<String, dynamic>>();
      var fTotal = 0;
      var fLongest = 0;
      for (final q in qs) {
        final choices = (q['choices'] as List).cast<String>();
        final a = q['answer'] as int;
        final keyLength = choices[a].length;
        var longestDistractor = 0;
        for (var i = 0; i < choices.length; i++) {
          if (i != a && choices[i].length > longestDistractor) {
            longestDistractor = choices[i].length;
          }
        }
        total++;
        fTotal++;
        // Strictly longest: a tie gives no exploitable signal, so only a
        // correct choice longer than every distractor counts as biased.
        if (keyLength > longestDistractor) {
          longest++;
          fLongest++;
          expect(keyLength - longestDistractor, lessThanOrEqualTo(_maxKeyExcess),
              reason: '${q['id']} in ${f.path}: the correct option is '
                  '$keyLength characters and the longest distractor is '
                  '$longestDistractor, so the key is '
                  '${keyLength - longestDistractor} characters longer; a key '
                  'more than $_maxKeyExcess characters longer than every '
                  'distractor is the tell. Lengthen a distractor.');
        }
      }
      perFile[f.path] = '$fLongest of $fTotal (${_pct(fLongest / fTotal)})';
      expect(fLongest / fTotal, lessThanOrEqualTo(_perFileCeiling),
          reason: '${f.path}: the correct choice is the longest option in '
              '$fLongest of $fTotal questions (${_pct(fLongest / fTotal)}), '
              'over the ${_pct(_perFileCeiling)} per-file ceiling');
    }
    final rate = longest / total;
    // Printed on every run, pass or fail, so check_bank.sh shows the measured
    // numbers without recomputing them anywhere else.
    print('longest-bias: $longest of $total correct options are the longest '
        'option (${_pct(rate)}), band ${_pct(_floor)}-${_pct(_ceiling)}; '
        'per file: $perFile');
    expect(
        rate,
        allOf(greaterThanOrEqualTo(_floor), lessThanOrEqualTo(_ceiling)),
        reason: 'the correct choice is the longest option in $longest of '
            '$total questions (${_pct(rate)}); the band is ${_pct(_floor)} to '
            '${_pct(_ceiling)} over $total questions. Per file: $perFile');
  });
}
