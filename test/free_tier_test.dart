import 'package:flutter_test/flutter_test.dart';
import 'package:realestateprep/core/config/app_config.dart';
import 'package:realestateprep/core/models/question.dart';
import 'package:realestateprep/core/monetization/free_tier.dart';

Question q(String id, String cat) => Question(
      id: id,
      categoryId: cat,
      question: 'q',
      choices: const ['a', 'b'],
      answerIndex: 0,
      explanation: 'e',
      source: 's',
    );

void main() {
  test('free is 35% per section capped at 100', () {
    expect(FreeTierGate.freeCountFor(42), 15);
    expect(FreeTierGate.freeCountFor(44), 16);
    expect(FreeTierGate.freeCountFor(1000), 100);
    expect(FreeTierGate.freeCountFor(0), 0);
    expect(AppConfig.freeFractionPerDomain, 0.35);
    expect(AppConfig.freeCapPerDomain, 100);
    expect(AppConfig.rewardedUnlockCount, 10);
  });

  test('gate locks past the free set and rewarded opens 10 more', () {
    final bank = [for (var i = 0; i < 42; i++) q('ow-$i', 'ownership')];
    final gate = FreeTierGate(bank: bank, pro: false);
    expect(gate.unlockedCount('ownership'), 15);
    expect(gate.lockedCount('ownership'), 27);
    expect(gate.isLocked(bank[15]), isTrue);
    final rewarded = FreeTierGate(
        bank: bank, pro: false, rewardedUnlocks: const {'ownership': 10});
    expect(rewarded.unlockedCount('ownership'), 25);
    final pro = FreeTierGate(bank: bank, pro: true);
    expect(pro.unlockedCount('ownership'), 42);
    expect(pro.totalLocked, 0);
  });
}
