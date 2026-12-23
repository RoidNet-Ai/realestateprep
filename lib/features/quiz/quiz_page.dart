import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/billing/billing.dart';
import '../../core/monetization/gate_provider.dart';
import '../../core/l10n/explanation_text.dart';
import '../../core/tts/read_aloud.dart';
import '../paywall/paywall_page.dart';
import 'session.dart';

class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key, required this.config});
  final QuizConfig config;

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  int _index = 0;
  final Map<int, int> _answers = {};
  int? _picked;
  bool _checked = false;
  late final Stopwatch _watch;
  Timer? _timer;
  int? _secondsLeft;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _limitHit()) {
        context.pushReplacement('/paywall',
            extra: const PaywallArgs(source: PaywallSource.limit));
      }
    });
    _watch = Stopwatch()..start();
    final limit = widget.config.timeLimitSec;
    if (limit != null) {
      _secondsLeft = limit;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => _secondsLeft = (_secondsLeft ?? 1) - 1);
        if ((_secondsLeft ?? 1) <= 0) _finish();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  QuizConfig get config => widget.config;

  final ScrollController _scroll = ScrollController();

  void _pick(int i) {
    if (config.mode == QuizMode.practice && _checked) return;
    setState(() {
      _picked = i;
      if (config.mode == QuizMode.exam) _answers[_index] = i;
    });
    // Practice: one tap answers AND shows correct/wrong + explanation
    // immediately (owner feedback: the answer did not appear). Exam mode
    // keeps feedback until the results screen, like the real exam.
    if (config.mode == QuizMode.practice) {
      _check();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut);
        }
      });
    }
  }

  Future<void> _check() async {
    if (_picked == null) return;
    final q = config.questions[_index];
    setState(() {
      _checked = true;
      _answers[_index] = _picked!;
    });
    await ref
        .read(progressProvider.notifier)
        .recordAnswer(q.id, _picked == q.answerIndex);
  }

  /// Free tier: weak-area drills are Pro, and one full mock exam per day.
  bool _limitHit() {
    if (!ref.read(billingProvider).gating) return false;
    if (config.proOnly) return true;
    // Backstop: a restored/deep-linked run holding locked bank questions
    // never starts for a free user.
    final gate = ref.read(freeTierGateProvider);
    if (config.questions.any(gate.isKnownLocked)) return true;
    return config.mode == QuizMode.exam &&
        ref.read(progressProvider).examsToday >= AppConfig.freeMocksPerDay;
  }

  void _next() {
    if (_index >= config.questions.length - 1) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _picked = config.mode == QuizMode.exam ? _answers[_index] : null;
      _checked = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final outcome = QuizOutcome(
      config: config,
      answers: Map.of(_answers),
      secondsUsed: _watch.elapsed.inSeconds,
    );
    if (config.mode == QuizMode.exam) {
      // Exam answers only count toward stats once, at the end.
      final notifier = ref.read(progressProvider.notifier);
      for (final e in _answers.entries) {
        final q = config.questions[e.key];
        await notifier.recordAnswer(q.id, e.value == q.answerIndex);
      }
      await notifier.recordExam(ExamResult(
        categoryId: config.categoryId,
        correct: outcome.correctCount,
        total: config.questions.length,
        passed: outcome.correctCount >=
            (config.questions.length * AppConfig.passScore).ceil(),
        secondsUsed: outcome.secondsUsed,
        dateIso: DateTime.now().toIso8601String(),
      ));
    }
    if (!mounted) return;
    context.pushReplacement('/results', extra: outcome);
  }

  Future<bool> _confirmQuit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('quitQuiz')),
        content: Text(ctx.tr('quitQuizBody')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('keepGoing'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('endSession'))),
        ],
      ),
    );
    return leave ?? false;
  }

  String _fmtTime(int sec) =>
      '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final q = config.questions[_index];
    final progress = ref.watch(progressProvider);
    final bookmarked = progress.bookmarks.contains(q.id);
    final isExam = config.mode == QuizMode.exam;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit() && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(config.title),
          actions: [
            IconButton(
              icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
              onPressed: () =>
                  ref.read(progressProvider.notifier).toggleBookmark(q.id),
            ),
            if (_secondsLeft != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    _fmtTime(_secondsLeft!),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: (_secondsLeft! < 60)
                          ? AppColors.wrong(context)
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / config.questions.length,
              minHeight: 4,
            ),
            // The counter sits outside the scrolling list so it is always fully
            // visible. Inside it, opening an explanation scrolled it half under
            // the app bar, which reads as a rendering fault rather than a scroll:
            // a caption sliced in half is worse than one that has scrolled away.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  context.tr('questionOf', {
                    'current': '${_index + 1}',
                    'total': '${config.questions.length}',
                  }),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(q.question,
                            style: Theme.of(context).textTheme.titleLarge,
                            textDirection: TextDirection.ltr),
                      ),
                      ReadAloudButton(
                        text: '${q.question}. ${[
                          for (var k = 0; k < q.choices.length; k++)
                            '${String.fromCharCode(65 + k)}. ${q.choices[k]}'
                        ].join('. ')}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < q.choices.length; i++)
                    _ChoiceTile(
                      text: q.choices[i],
                      index: i,
                      picked: _picked == i,
                      checked: _checked,
                      isCorrect: i == q.answerIndex,
                      showResult: !isExam && _checked,
                      onTap: () => _pick(i),
                    ),
                  if (!isExam && _checked) ...[
                    const SizedBox(height: 16),
                    _ExplanationCard(
                        correct: _picked == q.answerIndex, question: q),
                  ],
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: isExam
                      ? FilledButton(
                          onPressed: _picked == null ? null : _next,
                          child: Text(_index == config.questions.length - 1
                              ? context.tr('finishQuiz')
                              : context.tr('nextQuestion')),
                        )
                      : _checked
                          ? FilledButton(
                              onPressed: _next,
                              child: Text(
                                  _index == config.questions.length - 1
                                      ? context.tr('finishQuiz')
                                      : context.tr('nextQuestion')),
                            )
                          : Text(
                              context.tr('tapAnswerHint'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.text,
    required this.index,
    required this.picked,
    required this.checked,
    required this.isCorrect,
    required this.showResult,
    required this.onTap,
  });

  final String text;
  final int index;
  final bool picked;
  final bool checked;
  final bool isCorrect;
  final bool showResult;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color? border;
    Color? fill;
    IconData? icon;
    if (showResult) {
      if (isCorrect) {
        border = AppColors.correct(context);
        fill = AppColors.correctFill(context);
        icon = Icons.check_circle;
      } else if (picked) {
        border = AppColors.wrong(context);
        fill = AppColors.wrongFill(context);
        icon = Icons.cancel;
      }
    } else if (picked) {
      border = Theme.of(context).colorScheme.primary;
      fill = Theme.of(context).colorScheme.primary.withValues(alpha: 0.10);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fill ?? Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(8), bottomLeft: Radius.circular(8), bottomRight: Radius.circular(20)),
        child: InkWell(
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(8), bottomLeft: Radius.circular(8), bottomRight: Radius.circular(20)),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(8), bottomLeft: Radius.circular(8), bottomRight: Radius.circular(20)),
              border: Border.all(
                color: border ?? Theme.of(context).colorScheme.outlineVariant,
                width: border != null ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                // Letter key-tag, like a numbered key on a ring.
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: picked ? AppColors.gold : AppColors.emeraldSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold, width: 1.4),
                  ),
                  child: Text(
                    String.fromCharCode(65 + index),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.ink),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(text,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                            fontSize: 18, height: 1.35))),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon,
                      size: 20,
                      color: isCorrect ? AppColors.correct(context) : AppColors.wrong(context)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  const _ExplanationCard({required this.correct, required this.question});
  final bool correct;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final accent =
        correct ? AppColors.correct(context) : AppColors.wrong(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent, width: 2.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(correct ? Icons.check_circle : Icons.cancel,
                    size: 18,
                    color: correct ? AppColors.correct(context) : AppColors.wrong(context)),
                const SizedBox(width: 6),
                Text(
                  correct
                      ? context.tr('correctAnswer')
                      : context.tr('wrongAnswer'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: correct ? AppColors.correct(context) : AppColors.wrong(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${context.tr('correctAnswerIs')} '
              '${String.fromCharCode(65 + question.answerIndex)}. '
              '${question.choices[question.answerIndex]}',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: accent),
            ),
            const SizedBox(height: 10),
            Text(context.tr('explanation'),
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            ExplanationText(question,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 10),
            // The source is a citation, not a tag: it runs to a URL and a
            // fetch date, and a Chip clips it to one line. It gets its own row
            // and wraps.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.menu_book_outlined,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${context.tr('sourceLabel')}: ${question.source}',
                      style: Theme.of(context).textTheme.labelSmall,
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
