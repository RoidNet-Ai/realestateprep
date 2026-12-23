import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/house_art.dart';

/// Four short steps: welcome, license class, test date, daily
/// goal with a plan preview. The paywall follows right after the disclaimer.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;
  String _klass = 'A';
  final Set<String> _endorsements = {};
  String _window = 'month';
  int _goal = AppConfig.defaultDailyGoal;

  static const _options = <String, String>{};

  static const _steps = 4;

  Future<void> _finish() async {
    final n = ref.read(progressProvider.notifier);
    await n.completeOnboarding(_klass, _endorsements);
    await n.setTestWindow(_window);
    await n.setDailyGoal(_goal);
    if (mounted) context.go('/disclaimer');
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_step) {
      0 => _welcome(context),
      1 => _classStep(context),
      2 => _dateStep(context),
      _ => _goalStep(context),
    };
    // This page has no app bar, so the status bar icons sit on the page's own
    // background. Without this they stay white and the time is unreadable on
    // ivory - the defect visible in the release screenshot of 24 December.
    //
    // Fields set explicitly rather than with SystemUiOverlayStyle.light/.dark:
    // those two presets carry the navigation bar colour and its icon brightness,
    // not the status bar's, so they would leave the clock as it was and paint the
    // navigation bar black on a page that is otherwise ivory.
    //
    // statusBarBrightness is the iOS field and it is inverted by design: dark
    // brightness means light icons. statusBarIconBrightness is the Android one.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: SafeArea(
        child: Column(
          children: [
            // Key-handover progress: one gold key fills per step.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  for (var i = 0; i < _steps; i++) ...[
                    Icon(
                      i <= _step ? Icons.vpn_key : Icons.vpn_key_outlined,
                      size: 26,
                      color: i <= _step
                          ? AppColors.gold
                          : Theme.of(context).disabledColor,
                    ),
                    if (i < _steps - 1)
                      Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          color: i < _step
                              ? AppColors.gold
                              : Theme.of(context).dividerColor,
                        ),
                      ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [body],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(context.tr('back')),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () {
                      if (_step < _steps - 1) {
                        setState(() => _step++);
                      } else {
                        _finish();
                      }
                    },
                    child: Text(_step < _steps - 1
                        ? context.tr('continue')
                        : context.tr('onboardingDone')),
                  ),
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        // The house you are about to tour, drawn for this app.
        ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(26),
            topRight: Radius.circular(8),
            bottomLeft: Radius.circular(8),
            bottomRight: Radius.circular(26),
          ),
          child: const FacadeArt(variant: 0, height: 150),
        ),
        const SizedBox(height: 16),
        Text(context.tr('welcomeTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('welcomeSub'), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        for (final k in ['welcomeB1', 'welcomeB2', 'welcomeB3'])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Icon(Icons.vpn_key, size: 20, color: AppColors.gold),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr(k))),
            ]),
          ),
      ],
    );
  }

  Widget _classStep(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('onboardingTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('onboardingSubtitle'),
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 20),
        Text(context.tr('onboardingClass'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        RadioGroup<String>(
          groupValue: _klass,
          onChanged: (v) => setState(() => _klass = v ?? 'A'),
          child: Column(
            children: [
              for (final (code, title, desc) in [
                ('A', context.tr('classA'), context.tr('classADesc')),
              ])
                Card(
                  child: RadioListTile<String>(
                    value: code,
                    title: Text(title),
                    subtitle: Text(desc),
                  ),
                ),
            ],
          ),
        ),
        if (_options.isNotEmpty) const SizedBox(height: 20),
        if (_options.isNotEmpty)
          Text(context.tr('onboardingEndorsements'),
              style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _options.entries.where((e) =>
                (ref.watch(categoriesProvider).value ?? const <QuizCategory>[])
                    .any((c) => c.id == e.key)))
              FilterChip(
                label: Text(context.cat(e.key, e.value)),
                selected: _endorsements.contains(e.key),
                onSelected: (sel) => setState(() =>
                    sel ? _endorsements.add(e.key) : _endorsements.remove(e.key)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _dateStep(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('dateTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('dateSub'), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        RadioGroup<String>(
          groupValue: _window,
          onChanged: (v) => setState(() => _window = v ?? 'month'),
          child: Column(
            children: [
              for (final w in ['soon', 'month', 'later', 'none'])
                Card(
                  child: RadioListTile<String>(
                    value: w,
                    title: Text(context.tr('date_$w')),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _goalStep(BuildContext context) {
    final theme = Theme.of(context);
    final total = ref.watch(allQuestionsProvider).value?.length ?? 0;
    final days = total == 0 ? 0 : (total / _goal).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('goalTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(context.tr('goalSub'), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final n in AppConfig.dailyGoalOptions)
              ChoiceChip(
                label: Text('$n'),
                selected: _goal == n,
                onSelected: (_) => setState(() => _goal = n),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              context.tr('goalPlan',
                  {'n': '$_goal', 'total': '$total', 'days': '$days'}),
              style: theme.textTheme.titleMedium,
            ),
          ),
        ),
      ],
    );
  }
}
