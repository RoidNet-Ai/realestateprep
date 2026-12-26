@Tags(['screenshots'])
library;

// Screenshot generator. Run with:
//   flutter test test/screenshot_test.dart --update-goldens
// Goldens land in test/screenshots/*.png and are uploaded by CI.
// NOT part of the default test run (goldens are generated, not compared).

import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import 'package:realestateprep/core/l10n/strings.dart';
import 'package:realestateprep/features/exam/exam_page.dart';
import 'package:realestateprep/features/home/home_page.dart';
import 'package:realestateprep/features/quiz/quiz_page.dart';
import 'package:realestateprep/features/quiz/session.dart';
import 'package:realestateprep/features/stats/stats_page.dart';
import 'package:realestateprep/features/practice/practice_page.dart';
import 'package:realestateprep/features/cheatsheet/cheatsheet_page.dart';
import 'package:realestateprep/features/review/review_page.dart';
import 'package:realestateprep/features/quiz/results_page.dart';
import 'package:realestateprep/core/models/question.dart';
import 'package:realestateprep/core/data/question_repository.dart';
import 'package:realestateprep/core/state/app_state.dart';
import 'package:realestateprep/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  final roboto = FontLoader('Roboto')
    ..addFont(b('test/fonts/Roboto-Regular.ttf'))
    ..addFont(b('test/fonts/Roboto-Medium.ttf'))
    ..addFont(b('test/fonts/Roboto-Bold.ttf'));
  await roboto.load();
  // Check/cross glyphs on the results screen (Roboto has neither): a
  // separate family, reached through fontFamilyFallback in _storeTheme.
  final symbols = FontLoader('Symbols')
    ..addFont(b('test/fonts/NotoSansSymbols2-Regular.ttf'));
  await symbols.load();
  // The icon glyphs live in the engine's own Material font, which a widget
  // test does not load for you: without this every icon renders as an empty
  // box and the frames misrepresent the screens. The path comes from the SDK
  // that is running the test, and a missing font is fatal rather than skipped:
  // a capture that quietly renders empty icons still passes, so skipping here
  // would bake empty boxes into the goldens and call it a fix.
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = root == null
      ? null
      : File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons == null || !icons.existsSync()) {
    throw StateError('MaterialIcons font not found under FLUTTER_ROOT: $root');
  }
  final l = FontLoader('MaterialIcons')
    ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
  await l.load();
}

String _lang = 'en';
Brightness _bright = Brightness.light;

// Which surface to render. SHOT_SIZE=ipad draws the 12.9-inch iPad set;
// anything else draws the 6.7-inch phone set. Both are physical pixel sizes
// the App Store accepts.
final bool _ipad = Platform.environment['SHOT_SIZE'] == 'ipad';
final String _surfaceDir = _ipad ? '/ipad' : '';


// The test binding's default font paints every glyph as a solid block, and a
// style that names no font family resolves to it. On device those styles
// resolve to Roboto, so give the whole tree one real family here: the text
// theme covers inherited styles, the app bar title carries its own style, and
// _expectRealFont below fails the run if anything still falls back.
ButtonStyle? _familyButton(ButtonStyle? style) => style?.copyWith(
      textStyle: WidgetStateProperty.resolveWith((states) {
        final resolved = style.textStyle?.resolve(states) ?? const TextStyle();
        return resolved.copyWith(fontFamily: 'Roboto');
      }),
    );

ThemeData _storeTheme(Brightness brightness) {
  final base = AppTheme.build(brightness);
  return base.copyWith(
    textTheme: base.textTheme
        .apply(fontFamily: 'Roboto', fontFamilyFallback: ['Symbols']),
    primaryTextTheme: base.primaryTextTheme
        .apply(fontFamily: 'Roboto', fontFamilyFallback: ['Symbols']),
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle:
          base.appBarTheme.titleTextStyle?.copyWith(fontFamily: 'Roboto'),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: _familyButton(base.filledButtonTheme.style)),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: _familyButton(base.elevatedButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: _familyButton(base.outlinedButtonTheme.style)),
    textButtonTheme:
        TextButtonThemeData(style: _familyButton(base.textButtonTheme.style)),
  );
}

void _expectRealFont(WidgetTester tester) {
  for (final element in find.byType(Text).evaluate()) {
    final widget = element.widget as Text;
    final style = DefaultTextStyle.of(element).style.merge(widget.style);
    expect(
      style.fontFamily,
      'Roboto',
      reason: 'text "${widget.data ?? widget.textSpan?.toPlainText()}" '
          'falls back to the test font, which draws solid blocks',
    );
  }
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
) async {
  // Phone: 390x844 dp at 3x (1170x2532). iPad: 1024x1366 dp at 2x
  // (2048x2732). Both render store-frame text at a real device density.
  tester.view.physicalSize =
      _ipad ? const Size(2048, 2732) : const Size(1170, 2532);
  tester.view.devicePixelRatio = _ipad ? 2.0 : 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _storeTheme(_bright),
        locale: Locale(_lang),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: child,
      ),
    ),
  );
  // The bank is parsed off the main isolate and the home counts come from
  // FutureProviders, so a single wait is not enough: pump a few async cycles
  // until those futures have completed, otherwise the frames show
  // "0 of 0 questions".
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
  }
  await tester.pump(const Duration(milliseconds: 100));
}


/// The instant every frame is drawn at. These frames print today's count and a streak, so a
/// capture taken on the wall clock asserts the day it was shot: the frame goes red the next
/// day and the store page carries a date that ages. Pinned, both problems go away at once.
final DateTime kShotAt = DateTime.utc(2026, 12, 21, 9, 30);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots',
      (tester) => withClock(Clock.fixed(kShotAt), () async {
    await _loadFonts();
    // Seed realistic progress so the home screenshot shows a live app.
    final today = kShotAt.toIso8601String().substring(0, 10);
    // Real question ids: every category prefix, seven answered each, six of
    // them right, and one more answered wrong. Per-category accuracy on the
    // stats screen comes from these, so invented prefixes leave the table at
    // zero.
    //
    // 50 answered and 42 right is not a round number by choice: the exam result
    // below says 42 of 50, and the app writes an attempt for every question an
    // exam asked before it writes the result. A result with no attempts behind
    // it is a state no user can be in, and a result whose numbers disagree with
    // the attempts is a stats table that cannot add up.
    const prefixes = ['ca', 'lw', 'ma', 'ow', 'rs', 'td', 'vf'];
    final demoAttempts = <String, int>{};
    final demoCorrect = <String, int>{};
    final demoMissed = <String, int>{};
    for (final p in prefixes) {
      for (var i = 1; i <= 7; i++) {
        final id = '$p-${i.toString().padLeft(3, '0')}';
        demoAttempts[id] = 1;
        if (i <= 6) {
          demoCorrect[id] = 1;
        } else {
          demoMissed[id] = 0;
        }
      }
    }
    demoAttempts['td-008'] = 1; // the fiftieth answer, also wrong
    demoMissed['td-008'] = 0;
    SharedPreferences.setMockInitialValues({
      // Store frames seed Pro (owner order 2026-12-26): no price, free or
      // discount wording may appear in store art, in-screen included, and
      // the golden-key card and locked counts only render for free users.
      'pro_cached': true,
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': demoMissed,
        'bookmarks': <String>['ow-035', 'lw-028', 'ma-026'],
        'exams': <dynamic>[
          {
            'categoryId': 'mixed',
            'correct': 42,
            'total': 50,
            'passed': true,
            'secondsUsed': 1500,
            'dateIso': today,
          },
        ],
        'daily': {today: 14},
        'themeCode': 'system',
        'dailyGoal': 20,
        'onboarded': true,
        'targetClass': 'A',
        'endorsements': <String>[],
        'disclaimerAccepted': true,
        'lastCategory': 'ownership',
      }),
    });
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

    final repo = QuestionRepository();
    final general = (await tester.runAsync(() => repo.questionsFor('ownership')))!;
    final hazmat = (await tester.runAsync(() => repo.questionsFor('law')))!;
    final math = (await tester.runAsync(() => repo.questionsFor('math')))!;

    Future<void> shot(String name) async {
      _expectRealFont(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/$_lang$_surfaceDir/$name.png'),
      );
    }

    Future<void> answered(List<Question> qs, String cat, bool right) async {
      final q = qs.first;
      final pick = right ? q.answerIndex : (q.answerIndex + 1) % q.choices.length;
      // One tap answers and shows the explanation immediately.
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
      // Answering scrolls to the explanation, which can push the first line
      // of the question under the app bar. Ease back a little: the picked
      // questions are short enough that the whole stem and the whole source
      // line then fit in one frame.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 50));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en']) {
      _lang = lang;
      _bright = Brightness.light;

      // Short stems, short explanations and short sources, picked by id, so
      // each quiz frame holds the whole question, the explanation and the
      // whole source line at once with no scrolling. No choice or explanation
      // below carries price, free or discount wording.
      Question byId(List<Question> qs, String id) =>
          qs.firstWhere((q) => q.id == id);
      List<Question> run(List<Question> qs, String firstId) => [
            byId(qs, firstId),
            ...qs.where((q) => q.id != firstId).take(4),
          ];

      // Home and stats first, before answering moves the seeded counts, so
      // every frame shows the same progress numbers.
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('01_home');
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');

      final qs = run(general, 'ow-028'); // lien priority, short choices
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: Strings.debugTable[lang]!['cat_ownership']!,
                  questions: qs,
                  mode: QuizMode.practice,
                  categoryId: 'ownership')),
          prefs);
      await answered(qs, 'ownership', true);
      await shot('02_quiz');

      await _pumpScreen(tester, const PracticePage(), prefs);
      await shot('03_practice');

      await _pumpScreen(tester, const ExamPage(), prefs);
      await shot('04_exam');

      await _pumpScreen(tester, const CheatSheetPage(), prefs);
      await shot('06_cheatsheet');

      _bright = Brightness.dark;
      final hq = run(hazmat, 'lw-019'); // steering, fair housing
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: Strings.debugTable[lang]!['cat_law']!,
                  questions: hq,
                  mode: QuizMode.practice,
                  categoryId: 'law')),
          prefs);
      await answered(hq, 'law', true);
      await shot('07_dark_quiz');

      _bright = Brightness.light;
      await _pumpScreen(tester, const ReviewPage(), prefs);
      await tester.tap(find.textContaining('Bookmarked'));
      await tester.pumpAndSettle();
      await shot('08_review');

      final mq = run(math, 'ma-026'); // acres
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: Strings.debugTable[lang]!['cat_math']!,
                  questions: mq,
                  mode: QuizMode.practice,
                  categoryId: 'math')),
          prefs);
      await answered(mq, 'math', true);
      await shot('09_math');

      // A passed 20-question exam: 17 right, 3 missed, and the first missed
      // card is the short eminent-domain question so its source line is whole.
      final examQs = <Question>[
        byId(general, 'ow-035'),
        ...general.where((q) => q.id != 'ow-035').take(19),
      ];
      final answers = <int, int>{
        for (var i = 0; i < examQs.length; i++)
          i: (i == 0 || i == 5 || i == 11)
              ? (examQs[i].answerIndex + 1) % examQs[i].choices.length
              : examQs[i].answerIndex,
      };
      await _pumpScreen(
          tester,
          ResultsPage(
              outcome: QuizOutcome(
                  config: QuizConfig(
                      title: 'All categories mixed',
                      questions: examQs,
                      mode: QuizMode.exam,
                      categoryId: 'mixed'),
                  answers: answers,
                  secondsUsed: 1500)),
          prefs);
      await shot('10_results');

      // Results leaves a timer running; park on home so the test can end.
      await _pumpScreen(tester, const HomePage(), prefs);
      await tester.pump(const Duration(seconds: 2));
    }
  }));
}
