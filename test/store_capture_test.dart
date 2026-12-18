// Screenshot generator. Run with:
//   STORE_SHOTS=1 flutter test --no-pub test/screenshot_test.dart
//   STORE_LAYOUT=ipad|play7|play10 (default: phone); STORE_LANG selects one locale.
// Raw captures land in build/store-raw/ and are never committed.
// NOT part of the default test run (goldens are generated, not compared).

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:realestateprep/core/l10n/strings.dart';
import 'package:realestateprep/features/exam/exam_page.dart';
import 'package:realestateprep/features/home/home_page.dart';
import 'package:realestateprep/features/quiz/quiz_page.dart';
import 'package:realestateprep/features/quiz/results_page.dart';
import 'package:realestateprep/features/quiz/session.dart';
import 'package:realestateprep/features/stats/stats_page.dart';
import 'package:realestateprep/features/practice/practice_page.dart';
import 'package:realestateprep/features/search/search_page.dart';
import 'package:realestateprep/features/settings/settings_page.dart';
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
  if (_layout != 'phone') {
    final symbols =
        Platform.environment['STORE_SYMBOL_FONT'] ??
        '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';
    await (FontLoader('StoreCaptureSymbols')..addFont(b(symbols))).load();
  }
  await (FontLoader(
    'Ahem',
  )..addFont(b('test/fonts/Roboto-Regular.ttf'))).load();
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
    await l.load();
  }
}

final _layout = Platform.environment['STORE_LAYOUT'] ?? 'phone';
final _width = switch (_layout) {
  'ipad' => 1032,
  'play7' => 600,
  'play10' => 800,
  _ => 440,
};
final _height = switch (_layout) {
  'ipad' => 1376,
  'play7' => 960,
  'play10' => 1280,
  _ => 956,
};
final _captureKey = GlobalKey();
late QuestionRepository _repo;
String _lang = 'en';
Brightness _bright = Brightness.light;

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
) async {
  // Phone logical size (390x844 dp) at 3x so store-frame text reads
  // like a real phone, not a tablet.
  tester.view.physicalSize = Size(_width * 2, _height * 2);
  tester.view.devicePixelRatio = 2.0;
  await tester.pumpWidget(const SizedBox.shrink());
  final appTheme = AppTheme.build(_bright);
  final theme = child is ResultsPage
      ? appTheme.copyWith(
          textTheme: appTheme.textTheme.apply(
            fontFamilyFallback: ['StoreCaptureSymbols'],
          ),
        )
      : appTheme;
  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          questionRepositoryProvider.overrideWithValue(_repo),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          locale: Locale(_lang),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: child,
        ),
      ),
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots', (tester) async {
    addTearDown(tester.view.reset);
    await _loadFonts();
    // Seed realistic progress so the home screenshot shows a live app.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final repo = QuestionRepository();
    _repo = repo;
    final categories = (await tester.runAsync(repo.categories))!;
    final demoQuestions = <Question>[];
    for (final category in categories) {
      final items = (await tester.runAsync(
        () => repo.questionsFor(category.id),
      ))!;
      demoQuestions.addAll(items.take(5));
    }
    final demoAttempts = {for (final q in demoQuestions) q.id: 1};
    final demoCorrect = {
      for (var i = 0; i < demoQuestions.length; i++)
        if (i % 5 != 1) demoQuestions[i].id: 1,
    };
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': {demoQuestions[1].id: 0, demoQuestions[6].id: 0},
        'bookmarks': <String>[],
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

    final general = (await tester.runAsync(
      () => repo.questionsFor('ownership'),
    ))!;
    final hazmat = (await tester.runAsync(() => repo.questionsFor('law')))!;

    Future<void> shot(String name) async {
      final boundary =
          _captureKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          final file = File('build/store-raw/$_layout/$_lang/$name.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(bytes.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    Future<void> answered(List<Question> qs, String cat, bool right) async {
      final q = qs.first;
      final pick = right
          ? q.answerIndex
          : (q.answerIndex + 1) % q.choices.length;
      // One tap answers and shows the explanation immediately.
      await tester.ensureVisible(find.text(q.choices[pick]));
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en'].where(
      (lang) =>
          Platform.environment['STORE_LANG'] == null ||
          Platform.environment['STORE_LANG'] == lang,
    )) {
      _lang = lang;
      _bright = Brightness.light;
      if (_layout != 'phone') {
        final bank = (await tester.runAsync(repo.allQuestions))!;
        expect(bank.length, greaterThanOrEqualTo(50));
        final exam = List.generate(50, (i) => bank[i * bank.length ~/ 50]);
        final outcome = QuizOutcome(
          config: QuizConfig(
            title: Strings.debugTable[lang]!['examAllMixed']!,
            questions: exam,
            mode: QuizMode.exam,
            categoryId: 'mixed',
          ),
          answers: {
            for (var i = 0; i < exam.length; i++)
              i: i % 5 == 0
                  ? (exam[i].answerIndex + 1) % exam[i].choices.length
                  : exam[i].answerIndex,
          },
          secondsUsed: 1500,
        );
        expect(outcome.correctCount, 40);
        await _pumpScreen(tester, ResultsPage(outcome: outcome), prefs);
        expect(find.text('You passed'), findsOneWidget);
        final list = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(list.position.maxScrollExtent, greaterThan(0));
        await shot('12_results');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 3));
      }
      if (Platform.environment['STORE_ONLY_RESULTS'] == '1') continue;
      if (Platform.environment['STORE_ONLY_EXPLANATION'] != '1') {
        await _pumpScreen(tester, const HomePage(), prefs);
        await shot('01_home');
      }

      final qs = general.take(5).toList();
      final quiz = QuizConfig(
        title: Strings.debugTable[lang]!['cat_ownership']!,
        questions: qs,
        mode: QuizMode.practice,
        categoryId: 'ownership',
      );
      await _pumpScreen(tester, QuizPage(config: quiz), prefs);
      if (Platform.environment['STORE_ONLY_EXPLANATION'] != '1') {
        await shot('02_quiz');
      }
      await answered(qs, 'ownership', true);
      expect(find.text('Correct'), findsWidgets);
      await tester.drag(find.byType(ListView), const Offset(0, -420));
      await tester.pumpAndSettle();
      await shot('03_explanation');
      if (Platform.environment['STORE_ONLY_EXPLANATION'] == '1') continue;
      await _pumpScreen(tester, const ExamPage(), prefs);
      await shot('04_exam');
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');
      await _pumpScreen(tester, const PracticePage(), prefs);
      await shot('06_practice');

      _bright = Brightness.dark;
      final hq = hazmat.take(5).toList();
      await _pumpScreen(
        tester,
        QuizPage(
          config: QuizConfig(
            title: Strings.debugTable[lang]!['cat_law']!,
            questions: hq,
            mode: QuizMode.practice,
            categoryId: 'law',
          ),
        ),
        prefs,
      );
      await answered(hq, 'law', true);
      await shot('07_dark_quiz');
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('08_dark_home');

      _bright = Brightness.light;
      await _pumpScreen(tester, const SearchPage(), prefs);
      await tester.enterText(find.byType(TextField), 'mortgage');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pumpAndSettle();
      await shot('09_search');
      await _pumpScreen(tester, const SettingsPage(), prefs);
      await shot('10_settings');

      final dq = general.skip(7).take(5).toList();
      await _pumpScreen(
        tester,
        QuizPage(
          config: QuizConfig(
            title: Strings.debugTable[lang]!['cat_ownership']!,
            questions: dq,
            mode: QuizMode.practice,
            categoryId: 'daily',
          ),
        ),
        prefs,
      );
      await answered(dq, 'daily', true);
      await shot('11_daily');
    }
  }, skip: Platform.environment['STORE_SHOTS'] != '1');
}
