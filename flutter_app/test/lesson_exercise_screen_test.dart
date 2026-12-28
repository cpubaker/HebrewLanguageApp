import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/l10n/generated/app_localizations.dart';
import 'package:hebrew_language_flutter/models/guide_lesson_status.dart';
import 'package:hebrew_language_flutter/models/learning_bundle.dart';
import 'package:hebrew_language_flutter/models/lesson_document.dart';
import 'package:hebrew_language_flutter/models/lesson_exercise.dart';
import 'package:hebrew_language_flutter/screens/guide_screen.dart';
import 'package:hebrew_language_flutter/screens/lesson_exercise_screen.dart';
import 'package:hebrew_language_flutter/services/lesson_document_loader.dart';
import 'package:hebrew_language_flutter/services/lesson_exercise_loader.dart';
import 'package:hebrew_language_flutter/services/lesson_exercise_results_store.dart';
import 'package:material_ui/material_ui.dart';

const _heb = HebrewPhrase(
  text: 'הוּא מוֹרֶה',
  pronunciation: LocalizedText({'uk': 'гу морé', 'en': 'hu moré'}),
);

HebrewPhrase _word(String text, String say) => HebrewPhrase(
  text: text,
  pronunciation: LocalizedText({'uk': say, 'en': say}),
);

LessonExercise _choose() => const LessonExercise(
  id: 'choose',
  type: LessonExerciseType.choose,
  prompt: LocalizedText({'uk': 'Що це означає?', 'en': 'What does it mean?'}),
  phrase: _heb,
  options: [
    ExerciseOption(
      label: LocalizedText({'uk': 'він учитель', 'en': 'he is a teacher'}),
      isCorrect: true,
    ),
    ExerciseOption(
      label: LocalizedText({'uk': 'я учитель', 'en': 'I am a teacher'}),
    ),
  ],
  result: _heb,
  meaning: LocalizedText({'uk': 'переклад', 'en': 'translation'}),
  why: LocalizedText({'uk': 'пояснення один', 'en': 'why one'}),
);

LessonExercise _build() => LessonExercise(
  id: 'build',
  type: LessonExerciseType.build,
  prompt: const LocalizedText({'uk': 'Як сказати?', 'en': 'How do you say?'}),
  tiles: [
    _word('הוּא', 'гу'),
    _word('מוֹרֶה', 'морé'),
    _word('מוֹרָה', 'морá'),
  ],
  result: _heb,
  meaning: const LocalizedText({'uk': 'переклад', 'en': 'translation'}),
  why: const LocalizedText({'uk': 'пояснення два', 'en': 'why two'}),
);

Widget _app(Widget home, {String language = 'uk'}) => MaterialApp(
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a mistake is explained, repeated and not counted', (
    tester,
  ) async {
    final results = <LessonExerciseResult>[];
    await tester.pumpWidget(
      _app(
        LessonExerciseScreen(
          tasks: [_choose(), _build()],
          random: Random(1),
          onFinished: results.add,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Далі'), findsNothing);
    await _tap(tester, find.text('я учитель'));
    expect(find.text('Ось правильний варіант'), findsOneWidget);
    expect(find.text('пояснення один'), findsOneWidget);
    await _tap(tester, find.text('Далі'));

    await _tap(tester, find.text('הוּא'));
    await _tap(tester, find.text('מוֹרֶה'));
    await _tap(tester, find.text('Перевірити'));
    expect(find.text('Правильно'), findsOneWidget);
    await _tap(tester, find.text('Далі'));

    expect(find.text('Ще раз те, що не вийшло'), findsOneWidget);
    await _tap(tester, find.text('він учитель'));
    await _tap(tester, find.text('Далі'));

    expect(find.text('З першого разу: 1 із 2'), findsOneWidget);
    expect(results.single.correct, 1);
    expect(results.single.total, 2);
  });

  testWidgets('a wrong word order is not accepted and a tile can be returned', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(LessonExerciseScreen(tasks: [_build()], onFinished: (_) {})),
    );
    await tester.pumpAndSettle();
    final answerRow = find.byKey(const ValueKey('exercise_answer_row'));
    Finder placed(String text) =>
        find.descendant(of: answerRow, matching: find.text(text));

    await _tap(tester, find.text('מוֹרָה'));
    expect(placed('מוֹרָה'), findsOneWidget);
    await _tap(tester, find.text('מוֹרָה'));
    expect(placed('מוֹרָה'), findsNothing);

    await _tap(tester, find.text('מוֹרֶה'));
    await _tap(tester, find.text('הוּא'));
    await _tap(tester, find.text('Перевірити'));
    expect(find.text('Ось правильний варіант'), findsOneWidget);
  });

  testWidgets('pronunciation can be hidden and texts follow the language', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        LessonExerciseScreen(tasks: [_choose()], onFinished: (_) {}),
        language: 'en',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('What does it mean?'), findsOneWidget);
    expect(find.text('hu moré'), findsOneWidget);
    await _tap(tester, find.byTooltip('Hide pronunciation'));
    expect(find.text('hu moré'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits a small phone with large text, ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonExerciseScreen(
            tasks: [_build(), _choose()],
            onFinished: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Показати відповідь'));
      await _tap(tester, find.text('Далі'));

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'the lesson offers exercises, shows the best result and goes on',
    (tester) async {
      final store = _MemoryResultsStore();
      await tester.pumpWidget(
        _app(
          GuideDetailScreen(
            lesson: _lesson('a'),
            allLessons: [_lesson('a'), _lesson('b')],
            documentLoader: const _DocumentLoader(),
            initialStatus: GuideLessonStatus.studying,
            onStatusChanged: (_, _) => true,
            exerciseLoader: const _ExerciseLoader(),
            exerciseResultsStore: store,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> solve() async {
        await _tap(tester, find.text('він учитель'));
        await _tap(tester, find.text('Далі'));
        expect(find.text('Усе правильно з першого разу'), findsOneWidget);
      }

      await _tap(tester, find.text('Почати'));
      await solve();
      Navigator.of(tester.element(find.byType(LessonExerciseScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Найкращий результат: 1 із 1'), findsOneWidget);

      await _tap(tester, find.text('Пройти ще раз'));
      await solve();
      await _tap(tester, find.text('Наступна тема'));
      expect(find.text('Lesson b'), findsWidgets);
      // Lesson b has no exercises.
      expect(find.text('Перевірте себе'), findsNothing);
    },
  );
}

LessonEntry _lesson(String id) => LessonEntry(
  assetPath: 'assets/learning/input/guide/$id.md',
  displayName: id,
  lessonId: id,
);

class _DocumentLoader implements LessonDocumentLoader {
  const _DocumentLoader();

  @override
  Future<LessonDocument> load(String assetPath) async => LessonDocument(
    title: 'Lesson ${assetPath.split('/').last.split('.').first}',
    body: 'Text',
  );
}

class _ExerciseLoader implements LessonExerciseLoader {
  const _ExerciseLoader();

  @override
  Future<List<LessonExercise>> load(String lessonAssetPath) async =>
      lessonAssetPath.endsWith('/a.md') ? [_choose()] : const [];
}

class _MemoryResultsStore implements LessonExerciseResultsStore {
  final Map<String, LessonExerciseResult> _results = {};

  @override
  Future<LessonExerciseResult?> load(String lessonKey) async =>
      _results[lessonKey];

  @override
  Future<LessonExerciseResult> saveIfBest(
    String lessonKey,
    LessonExerciseResult result,
  ) async => _results[lessonKey] = result;
}
