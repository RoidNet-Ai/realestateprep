import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../billing/billing.dart';
import '../data/question_repository.dart';
import '../state/app_state.dart';
import 'free_tier.dart';

/// The live free/Pro gate over the whole bank. Fail-closed: Pro comes
/// from billing alone, so no key / failed configure keeps paid locked.
final freeTierGateProvider = Provider<FreeTierGate>((ref) {
  final bank = ref.watch(allQuestionsProvider).value ?? const [];
  final billing = ref.watch(billingProvider);
  final progress = ref.watch(progressProvider);
  return FreeTierGate(
    bank: bank,
    pro: billing.pro,
    rewardedUnlocks: progress.rewardedUnlocks,
  );
});
