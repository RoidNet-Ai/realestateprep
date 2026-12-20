import 'package:flutter_test/flutter_test.dart';
import 'package:realestateprep/core/l10n/strings.dart';
import 'package:realestateprep/features/practice/practice_page.dart';

void main() {
  final tr = Strings('en').t;

  test('a Pro tile prints no free-tier pair: every door is open, so the '
      'sentence would read "84 free of 84"', () {
    final line = tileSubtitleFor(
        tr: tr, pro: true, total: 84, answered: 8, missed: 3, unlocked: 84, locked: 0);
    expect(line.toLowerCase().contains('free'), isFalse);
    expect(line.contains('locked'), isFalse);
    expect(line.contains('84'), isTrue); // the section size still shows
  });

  test('a free tile prints what is open, the section size, and what is locked',
      () {
    final line = tileSubtitleFor(
        tr: tr, pro: false, total: 84, answered: 8, missed: 3, unlocked: 30, locked: 54);
    expect(line.contains('30 of 84 free'), isTrue);
    expect(line.contains('54 locked'), isTrue);
  });

  test('a free tile with nothing locked says all of it is free, and drops the '
      'locked part rather than printing "0 locked"', () {
    final line = tileSubtitleFor(
        tr: tr, pro: false, total: 84, answered: 8, missed: 3, unlocked: 84, locked: 0);
    expect(line.contains('All 84 free'), isTrue);
    expect(line.contains('84 of 84'), isFalse);
    expect(line.contains('locked'), isFalse);
  });
}
