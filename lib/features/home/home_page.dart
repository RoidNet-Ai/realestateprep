import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/native_ad_tile.dart';
import '../../core/ads/rewarded_ad.dart';
import '../../core/billing/billing.dart';
import '../../core/monetization/free_tier.dart';
import '../../core/monetization/gate_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/house_art.dart';
import '../quiz/session.dart';

/// Home is a house tour, not a category list: a blueprint listing header,
/// a "closing day" deal-progress card, three arched-door shortcuts, the
/// golden-key rewarded card, then one wide property card per room
/// (exam section) with its own drawn facade.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);
    final total = allAsync.value?.length ?? 0;
    final pct = total == 0 ? 0 : (progress.answeredCount / total * 100).round();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _ListingHeader(pct: pct),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DealProgress(progress: progress, total: total, pct: pct),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _DoorAction(
                        icon: Icons.assignment_turned_in_outlined,
                        label: context.tr('homeQuickExam'),
                        onTap: () => context.push('/exam'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DoorAction(
                        icon: Icons.replay_outlined,
                        label: context.tr('homeQuickMissed'),
                        onTap: () => context.push('/review'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DoorAction(
                        icon: Icons.wb_sunny_outlined,
                        label: context.tr('homeQuickDaily'),
                        onTap: () {
                          final all = ref
                              .read(freeTierGateProvider)
                              .unlockedOnly(
                                  allAsync.value ?? const <Question>[]);
                          if (all.isEmpty) return;
                          final now = DateTime.now();
                          final day = DateTime(now.year, now.month, now.day)
                                  .millisecondsSinceEpoch ~/
                              86400000;
                          final q = all[(day * 7919) % all.length];
                          context.push('/quiz',
                              extra: QuizConfig(
                                title: context.tr('homeQuickDaily'),
                                questions: [q],
                                mode: QuizMode.practice,
                                categoryId: 'daily',
                              ));
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (cats.isNotEmpty) _RewardedCard(categoryId: cats.first.id),
                const NativeAdTile(),
                const SizedBox(height: 18),
                Text(context.tr('homeCategories'),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(context.tr('tourSub'),
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                for (var i = 0; i < cats.length; i++) ...[
                  _RoomCard(
                      category: cats[i], index: i, roomTotal: cats.length),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Emerald listing header: blueprint floor plan, app name, greeting and a
/// gold key badge with the answered percent, like a price tag on a listing.
class _ListingHeader extends StatelessWidget {
  const _ListingHeader({required this.pct});
  final int pct;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.emeraldDeep,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            const Positioned.fill(child: BlueprintArt(height: 190)),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const GoldenKeyArt(size: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.tr('appName'),
                          style: const TextStyle(
                            color: AppColors.ivory,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.search,
                            color: AppColors.ivory),
                        onPressed: () => context.push('/search'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.bar_chart,
                            color: AppColors.ivory),
                        onPressed: () => context.push('/stats'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('homeGreeting'),
                    style: const TextStyle(
                      color: AppColors.ivory,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(14),
                        topRight: Radius.circular(4),
                        bottomLeft: Radius.circular(4),
                        bottomRight: Radius.circular(14),
                      ),
                    ),
                    child: Text(
                      '$pct%',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Deal progress: answered count, pass chance, today and streak, drawn as
/// steps toward closing day with a gold path.
class _DealProgress extends StatelessWidget {
  const _DealProgress(
      {required this.progress, required this.total, required this.pct});
  final ProgressData progress;
  final int total;
  final int pct;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.vpn_key_outlined,
                    color: AppColors.gold, size: 26),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(context.tr('homeReadiness'),
                      style: Theme.of(context).textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: total == 0 ? 0 : progress.answeredCount / total,
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 8),
            Text(context.tr('homeOfBank',
                {'done': '${progress.answeredCount}', 'total': '$total'})),
            const SizedBox(height: 6),
            _PassChance(progress: progress, total: total),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: [
                Text(context.tr('homeDailyProgress', {
                  'done': '${progress.todayCount}',
                  'goal': '${progress.dailyGoal}'
                })),
                Text(context.tr('homeStreak', {'n': '${progress.streak}'})),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Arched-door shortcut tile: tall rounded top like a front door, gold knob.
class _DoorAction extends StatelessWidget {
  const _DoorAction(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Material(
      color: light ? AppColors.emerald : AppColors.nightCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(44),
          topRight: Radius.circular(44),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
        side: BorderSide(color: AppColors.gold, width: 1.4),
      ),
      child: InkWell(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(44),
          topRight: Radius.circular(44),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 14),
          child: Column(
            children: [
              Icon(icon, color: AppColors.goldBright, size: 30),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.ivory,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppColors.gold,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One room of the house = one exam section, as a wide property card:
/// drawn facade on top, room number tag, open/locked doors, enter button.
class _RoomCard extends ConsumerWidget {
  const _RoomCard(
      {required this.category, required this.index, required this.roomTotal});
  final QuizCategory category;
  final int index;
  final int roomTotal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    final progress = ref.watch(progressProvider);
    final answered =
        questions.where((q) => progress.attempts.containsKey(q.id)).length;
    final gate = FreeTierGate.forDomain(
      domainQuestions: questions,
      pro: ref.watch(billingProvider).pro,
      rewardedUnlocks: progress.rewardedUnlocks,
    );
    final locked = gate.lockedCount(category.id);
    final open = gate.unlockedCount(category.id);
    final empty = questions.isEmpty;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: empty
            ? () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(context.tr('emptyCategoryBody'))))
            : () {
                ref
                    .read(progressProvider.notifier)
                    .setLastCategory(category.id);
                context.push(
                  '/quiz',
                  extra: QuizConfig(
                    title: context.cat(category.id, category.title),
                    questions: gate.unlockedOnly(questions)..shuffle(),
                    mode: QuizMode.practice,
                    categoryId: category.id,
                  ),
                );
              },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                FacadeArt(variant: index, height: 96),
                PositionedDirectional(
                  top: 10,
                  start: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      context.tr('roomOf',
                          {'n': '${index + 1}', 'total': '$roomTotal'}),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.cat(category.id, category.title),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (!empty)
                        _AccuracyBadge(
                            questions: questions, progress: progress),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (empty)
                    Text(context.tr('comingSoon'))
                  else ...[
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.door_front_door_outlined,
                              size: 19, color: AppColors.emerald),
                          const SizedBox(width: 4),
                          Text(context.tr('openDoors', {'n': '$open'})),
                        ]),
                        if (locked > 0)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.lock_outline,
                                size: 19, color: AppColors.gold),
                            const SizedBox(width: 4),
                            Text(context.tr('lockedDoors', {'n': '$locked'})),
                          ]),
                        if (answered > 0)
                          Text(context.tr('doneN', {'n': '$answered'})),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: questions.isEmpty
                          ? 0
                          : answered / questions.length,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          context.tr('enterRoom'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Directionality.of(context) == TextDirection.rtl
                              ? Icons.arrow_back
                              : Icons.arrow_forward,
                          size: 20,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estimated chance of passing: logistic on accuracy around the pass mark,
/// scaled by bank coverage. Shown as an estimate.
class _PassChance extends StatelessWidget {
  const _PassChance({required this.progress, required this.total});
  final ProgressData progress;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (progress.answeredCount < 20 || total == 0) {
      return Text(context.tr('homePassChanceNeed'),
          style: Theme.of(context).textTheme.bodyMedium);
    }
    final acc = progress.accuracy;
    final p = 1 / (1 + math.exp(-(acc - AppConfig.passScore) * 12));
    final coverage = math.min(1.0, progress.answeredCount / (total * 0.5));
    final pct = math.min(99, (p * coverage * 100).round());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(context.tr('homePassChance'),
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            Text('$pct%', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 2),
        Text(context.tr('homePassChanceNote'),
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Per-room accuracy chip: icon + percent, colour is never the only signal.
class _AccuracyBadge extends StatelessWidget {
  const _AccuracyBadge({required this.questions, required this.progress});
  final List<Question> questions;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    var attempts = 0;
    var correct = 0;
    for (final q in questions) {
      attempts += progress.attempts[q.id] ?? 0;
      correct += progress.correct[q.id] ?? 0;
    }
    if (attempts == 0) return const SizedBox.shrink();
    final pct = (correct / attempts * 100).round();
    final Color color;
    final IconData icon;
    if (pct >= 90) {
      color = AppColors.correct(context);
      icon = Icons.check_circle;
    } else if (pct >= 70) {
      color = AppColors.warning(context);
      icon = Icons.timelapse;
    } else {
      color = AppColors.wrong(context);
      icon = Icons.error_outline;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 4),
        Text('$pct%',
            style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}

/// Golden-key rewarded entry on Home, visible before the free quota is
/// used up: watch a short video, 10 more questions open in the first room.
class _RewardedCard extends ConsumerStatefulWidget {
  const _RewardedCard({required this.categoryId});
  final String categoryId;

  @override
  ConsumerState<_RewardedCard> createState() => _RewardedCardState();
}

class _RewardedCardState extends ConsumerState<_RewardedCard> {
  bool _watching = false;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(billingProvider).pro) return const SizedBox.shrink();
    final gate = ref.watch(freeTierGateProvider);
    if (gate.lockedCount(widget.categoryId) <= 0) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.emeraldDeep,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(26),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(26),
        ),
        border: Border.all(color: AppColors.gold, width: 1.6),
      ),
      child: InkWell(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(26),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(26),
        ),
        onTap: _watching
            ? null
            : () async {
                setState(() => _watching = true);
                final earned = await ref.read(rewardedAdRunnerProvider)();
                if (!mounted) return;
                if (earned) {
                  await ref.read(progressProvider.notifier).addRewardedUnlock(
                      widget.categoryId, AppConfig.rewardedUnlockCount);
                }
                if (!mounted) return;
                setState(() => _watching = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(earned
                        ? context.tr('adRewardEarned',
                            {'n': '${AppConfig.rewardedUnlockCount}'})
                        : context.tr('adUnavailable'))));
              },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const GoldenKeyArt(size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('rewardedCardTitle'),
                      style: const TextStyle(
                        color: AppColors.ivory,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('rewardedCardBody'),
                      style: const TextStyle(
                          color: AppColors.ivory, fontSize: 15),
                    ),
                  ],
                ),
              ),
              if (_watching)
                const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: AppColors.goldBright))
              else
                const Icon(Icons.ondemand_video_outlined,
                    color: AppColors.goldBright, size: 30),
            ],
          ),
        ),
      ),
    );
  }
}
