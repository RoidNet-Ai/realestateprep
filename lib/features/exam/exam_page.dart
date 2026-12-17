import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/monetization/gate_provider.dart';
import '../quiz/session.dart';

/// Exam simulator: timed sessions with no feedback until the end.
class ExamPage extends ConsumerWidget {
  const ExamPage({super.key});

  List<Question> _pick(List<Question> pool, int n) {
    final copy = List<Question>.of(pool)..shuffle();
    return copy.take(n).toList();
  }

  int _timeFor(int n) => n * AppConfig.examTimePerQuestionSec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final allAsync = ref.watch(allQuestionsProvider);
    final all = ref.watch(freeTierGateProvider).unlockedOnly(allAsync.value ?? const <Question>[]);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('examTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('examSubtitle',
                {'pct': '${(AppConfig.passScore * 100).round()}'}),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          _ExamTile(
            title: context.tr('cheatSheetTitle'),
            count: 0,
            timeSec: 0,
            icon: Icons.calculate_outlined,
            onTap: () => context.push('/cheatsheet'),
            hideMeta: true,
          ),
          const _CustomTestCard(),
          if (all.isNotEmpty)
            _ExamTile(
              title: context.tr('examAllMixed'),
              count: all.length < 50 ? all.length : 50,
              timeSec: _timeFor(all.length < 50 ? all.length : 50),
              icon: Icons.shuffle,
              onTap: () {
                final n = all.length < 50 ? all.length : 50;
                context.push('/quiz',
                    extra: QuizConfig(
                      title: context.tr('examAllMixed'),
                      questions: _pick(all, n),
                      mode: QuizMode.exam,
                      categoryId: 'mixed',
                      timeLimitSec: _timeFor(n),
                    ));
              },
            ),
          for (final c in cats)
            _CategoryExamTile(category: c, pick: _pick, timeFor: _timeFor),
        ],
      ),
    );
  }
}

class _CategoryExamTile extends ConsumerWidget {
  const _CategoryExamTile(
      {required this.category, required this.pick, required this.timeFor});
  final QuizCategory category;
  final List<Question> Function(List<Question>, int) pick;
  final int Function(int) timeFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(freeTierGateProvider).unlockedOnly(
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const []);
    if (questions.isEmpty) return const SizedBox.shrink();
    final n = questions.length < 20 ? questions.length : 20;
    return _ExamTile(
      title: context.cat(category.id, category.title),
      count: n,
      timeSec: timeFor(n),
      icon: Icons.assignment_outlined,
      onTap: () => context.push('/quiz',
          extra: QuizConfig(
            title: '${context.cat(category.id, context.cat(category.id, category.title))} ${context.tr('examSuffix')}',
            questions: pick(questions, n),
            mode: QuizMode.exam,
            categoryId: category.id,
            timeLimitSec: timeFor(n),
          )),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.title,
    required this.count,
    required this.timeSec,
    required this.icon,
    required this.onTap,
    this.hideMeta = false,
  });
  final bool hideMeta;
  final String title;
  final int count;
  final int timeSec;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final countStr = context.tr('examQuestions', {'n': '$count'});
    final minStr =
        context.tr('examMinutes', {'n': '${(timeSec / 60).round()}'});
    return Card(
      child: ListTile(
        leading:
            Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: hideMeta ? null : Text('$countStr  ·  $minStr'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Custom full test: pick sections in the order you want to sit them, then
/// run them back to back under one whole-test timer (about a minute per
/// question, like the real sections).
class _CustomTestCard extends ConsumerStatefulWidget {
  const _CustomTestCard();

  @override
  ConsumerState<_CustomTestCard> createState() => _CustomTestCardState();
}

class _CustomTestCardState extends ConsumerState<_CustomTestCard> {
  final _order = <String>[];

  void _toggle(String id) => setState(() {
        _order.contains(id) ? _order.remove(id) : _order.add(id);
      });

  Future<void> _start(List<QuizCategory> cats) async {
    if (_order.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('customTestEmpty'))));
      return;
    }
    final repo = ref.read(questionRepositoryProvider);
    final gate = ref.read(freeTierGateProvider);
    final questions = <Question>[];
    for (final id in _order) {
      final pool = gate.unlockedOnly(await repo.questionsFor(id))..shuffle();
      questions.addAll(pool);
    }
    if (!mounted) return;
    context.push('/quiz',
        extra: QuizConfig(
          title: context.tr('customTestTitle'),
          questions: questions,
          mode: QuizMode.exam,
          categoryId: 'mixed',
          timeLimitSec: questions.length * AppConfig.examTimePerQuestionSec,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    if (cats.isEmpty) return const SizedBox.shrink();
    return Card(
      child: ExpansionTile(
        leading: Icon(Icons.view_agenda_outlined,
            color: Theme.of(context).colorScheme.primary),
        title: Text(context.tr('customTestTitle')),
        subtitle: Text(context.tr('customTestSub')),
        childrenPadding:
            const EdgeInsets.only(left: 16, right: 16, bottom: 12),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(context.tr('customTestPick'),
                style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in cats)
                FilterChip(
                  avatar: _order.contains(c.id)
                      ? CircleAvatar(
                          radius: 10,
                          child: Text('${_order.indexOf(c.id) + 1}',
                              style: const TextStyle(fontSize: 11)))
                      : null,
                  label: Text(context.cat(c.id, c.title)),
                  selected: _order.contains(c.id),
                  onSelected: (_) => _toggle(c.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _start(cats),
            icon: const Icon(Icons.play_arrow),
            label: Text(context.tr('customTestStart')),
          ),
        ],
      ),
    );
  }
}
