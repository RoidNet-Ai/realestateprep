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
import '../quiz/session.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const Map<String, IconData> _icons = {
    'calculate': Icons.calculate,
    'menu_book': Icons.menu_book,
    'spellcheck': Icons.spellcheck,
    'translate': Icons.translate,
    'accessibility_new': Icons.accessibility_new,
    'biotech': Icons.biotech,
    'school': Icons.school,
    'warning': Icons.warning_amber,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);
    final total = allAsync.value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('appName')),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => context.push('/stats'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('homeGreeting'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(context.tr('homeReadiness'),
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                      Text(
                        total == 0
                            ? '0%'
                            : '${(progress.answeredCount / total * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : progress.answeredCount / total,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(context.tr('homeOfBank',
                      {'done': '${progress.answeredCount}', 'total': '$total'})),
                  const SizedBox(height: 8),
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
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.timer_outlined,
                  label: context.tr('homeQuickExam'),
                  onTap: () => context.push('/exam'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAction(
                  icon: Icons.replay_outlined,
                  label: context.tr('homeQuickMissed'),
                  onTap: () => context.push('/review'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAction(
                  icon: Icons.wb_sunny_outlined,
                  label: context.tr('homeQuickDaily'),
                  onTap: () {
                    final all = ref.read(freeTierGateProvider).unlockedOnly(allAsync.value ?? const <Question>[]);
                    if (all.isEmpty) return;
                    // Same question all day: index from the calendar date.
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
          const SizedBox(height: 12),
          if (cats.isNotEmpty) _RewardedCard(categoryId: cats.first.id),
          const NativeAdTile(),
          const SizedBox(height: 20),
          Text(context.tr('homeCategories'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final c in cats) _CategoryTile(category: c, icons: _icons),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.category, required this.icons});
  final QuizCategory category;
  final Map<String, IconData> icons;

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
    final empty = questions.isEmpty;
    final allSample = questions.isNotEmpty && questions.every((q) => q.sample);

    return Card(
      child: ListTile(
        leading: Icon(icons[category.icon] ?? Icons.school,
            color: empty
                ? Theme.of(context).disabledColor
                : Theme.of(context).colorScheme.primary),
        title: Row(
          children: [
            Flexible(child: Text(context.cat(category.id, category.title))),
            if (allSample) ...[
              const SizedBox(width: 6),
              Chip(
                label: Text(context.tr('sampleTag')),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        subtitle: Text(empty
            ? context.tr('comingSoon')
            : context.tr('freeOfTotal', {
                  'free': '${gate.unlockedCount(category.id)}',
                  'total': '${questions.length}',
                }) +
                (locked > 0
                    ? '  ·  ${context.tr('lockedCount', {'locked': '$locked'})}'
                    : '') +
                (answered > 0
                    ? '  ·  ${context.tr('doneN', {'n': '$answered'})}'
                    : '')),
        trailing: empty
            ? null
            : _AccuracyBadge(questions: questions, progress: progress),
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
      ),
    );
  }
}

/// Estimated chance of passing: logistic on accuracy around the 80% pass
/// mark, scaled by how much of the bank was covered. Shown as an estimate.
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

/// Per-category accuracy chip: icon + percent, so colour is never the only
/// signal. Hidden until at least one question was answered.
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
    if (attempts == 0) return const Icon(Icons.chevron_right);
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
        const Icon(Icons.chevron_right),
      ],
    );
  }
}

/// Rewarded entry on Home, visible before the free quota is used up:
/// watch a short video, 10 more questions open in the first section.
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
    return Card(
      child: ListTile(
        leading: Icon(Icons.ondemand_video_outlined,
            color: Theme.of(context).colorScheme.primary),
        title: Text(context.tr('rewardedCardTitle')),
        subtitle: Text(context.tr('rewardedCardBody')),
        trailing: _watching
            ? const SizedBox(
                width: 20, height: 20, child: CircularProgressIndicator())
            : const Icon(Icons.chevron_right),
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
      ),
    );
  }
}
