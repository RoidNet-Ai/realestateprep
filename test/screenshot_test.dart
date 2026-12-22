@Tags(['screenshots'])
library;

// Screenshot generator. Run with:
//   flutter test test/screenshot_test.dart --update-goldens
// Goldens land in test/screenshots/*.png and are uploaded by CI.
// NOT part of the default test run (goldens are generated, not compared).

import 'dart:convert';
import 'dart:io';

import 'package:realestateprep/core/l10n/strings.dart';
import 'package:realestateprep/features/exam/exam_page.dart';
import 'package:realestateprep/features/home/home_page.dart';
import 'package:realestateprep/features/quiz/quiz_page.dart';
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
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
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


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots', (tester) async {
    await _loadFonts();
    // Seed realistic progress so the home screenshot shows a live app.
    final today = DateTime.now().toIso8601String().substring(0, 10);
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
      // Store frames show the app a reader will actually see: the free tier,
      // as it is before they have bought anything. The one thing a store set
      // must not do is promise a screen the buyer cannot reach without paying.
      // If the free tier looks thin in the art, the fix is a richer free tier
      // or a line that says plainly what is behind the upgrade - not a photo of
      // the upgrade.
      'pro_cached': false,
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': demoMissed,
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

    final repo = QuestionRepository();
    final general = (await tester.runAsync(() => repo.questionsFor('ownership')))!;
    final hazmat = (await tester.runAsync(() => repo.questionsFor('law')))!;

    Future<void> shot(String name) async {
      _expectRealFont(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/$_lang$_surfaceDir/$name.png'),
      );
    }

    // Answering scrolls the page so the explanation is visible, which pushes
    // the stem off the top of the screen. Bring it back before the shot so the
    // frame shows the whole question.
    Future<void> backToTop() async {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
      await tester.pumpAndSettle();
    }

    // The frame promises the source behind the answer, so scroll until the
    // source line is inside the frame, not below the fold.
    Future<void> showSource() async {
      final source = find.textContaining('Source');
      if (source.evaluate().isEmpty) return;
      await tester.scrollUntilVisible(
        source.first,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    Future<void> answered(List<Question> qs, String cat, bool right) async {
      final q = qs.first;
      final pick = right ? q.answerIndex : (q.answerIndex + 1) % q.choices.length;
      // One tap answers and shows the explanation immediately.
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en']) {
      _lang = lang;
      _bright = Brightness.light;

      // A short stem and a short explanation, so the frame can hold the
      // question, the explanation and its source line at once. The frame
      // claims "every answer explained, with the source behind it", so the
      // source line has to be inside it.
      final shortQs = general
          .where((q) => q.explanation.length <= 110 && q.question.length <= 95)
          .toList();
      // Twenty questions, like the exam mode's Ownership set the frame shows
      // beside it, and the first one short so the stem, the options and the
      // explanation all fit above the sticky bar.
      // Twenty questions in bank order, like the exam mode's Ownership set the
      // frame shows beside it. Bank order matters: a reordered list can reach a
      // question the free tier has not opened, and the page then sends the user
      // to the paywall instead of rendering.
      final first20 = general.take(20).toList();
      final lead = first20.reduce((a, b) =>
          (a.question.length + a.explanation.length) <=
                  (b.question.length + b.explanation.length)
              ? a
              : b);
      final qs = [lead, ...first20.where((q) => !identical(q, lead))];
      final quiz = QuizConfig(
        title: Strings.debugTable[lang]!['cat_ownership']!,
        questions: qs,
        mode: QuizMode.practice,
        categoryId: 'ownership',
      );
      await _pumpScreen(tester, QuizPage(config: quiz), prefs);
      await answered(qs, 'ownership', false);
      // The explanation ends above the sticky bar and the source card sits
      // entirely behind it, so the frame shows a clean edge instead of a line of
      // glyphs sliced by the button.
      await backToTop();
      // A short nudge so the source card sits entirely behind the sticky bar:
      // the explanation ends cleanly instead of a line of glyphs being sliced.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -72));
      await tester.pumpAndSettle();
      await shot('02_quiz');
      await _pumpScreen(tester, const ExamPage(), prefs);
      // Move the mode list by a few pixels so its cut lands in the gap between
      // two rows rather than through the last row's text.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -62));
      await tester.pumpAndSettle();
      await shot('04_exam');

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
                  categoryId: 'law')),
          prefs);
      await answered(hq, 'law', true);
      await backToTop();
      await shot('07_dark_quiz');

      _bright = Brightness.light;
      await _pumpScreen(tester, const SearchPage(), prefs);
      await tester.enterText(find.byType(TextField), 'mortgage');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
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
                  categoryId: 'daily')),
          prefs);
      await answered(dq, 'daily', true);
      await backToTop();
      await shot('11_daily');

      // Stats and both home frames come from the same finished state, so no
      // two frames can show a different total for the same app.
      _bright = Brightness.light;
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('01_home');
      _bright = Brightness.dark;
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('08_dark_home');
    }
  });
}
