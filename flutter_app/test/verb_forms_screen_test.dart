import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/l10n/generated/app_localizations.dart';
import 'package:hebrew_language_flutter/models/learning_bundle.dart';
import 'package:hebrew_language_flutter/models/lesson_document.dart';
import 'package:hebrew_language_flutter/screens/lesson_exercise_screen.dart';
import 'package:hebrew_language_flutter/screens/verb_forms_screen.dart';
import 'package:hebrew_language_flutter/services/lesson_document_loader.dart';
import 'package:hebrew_language_flutter/services/lesson_exercise_results_store.dart';
import 'package:hebrew_language_flutter/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_test_harness.dart';

const _lessons = <LessonEntry>[
  LessonEntry(
    assetPath: 'assets/learning/input/verbs/21_write.md',
    displayName: '21 write',
  ),
];

class _MemoryResultsStore implements LessonExerciseResultsStore {
  final Map<String, LessonExerciseResult> saved = {};

  @override
  Future<LessonExerciseResult?> load(String lessonKey) async =>
      saved[lessonKey];

  @override
  Future<LessonExerciseResult> saveIfBest(
    String lessonKey,
    LessonExerciseResult result,
  ) async => saved[lessonKey] = result;
}

class _BrokenLoader implements LessonDocumentLoader {
  @override
  Future<LessonDocument> load(String assetPath) async =>
      const LessonDocument(title: 'Писати', body: '');
}

Future<void> _pump(
  WidgetTester tester, {
  required LessonDocumentLoader loader,
  required LessonExerciseResultsStore store,
  ThemeData? theme,
}) async {
  await useTallMobileViewport(tester, size: const Size(360, 740));
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      locale: const Locale('uk'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: VerbFormsScreen(
          lessons: _lessons,
          documentLoader: loader,
          resultsStore: store,
          random: Random(5),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String tense) async {
  await tester.tap(find.text(tense));
  // The lesson is read from a real file, outside the fake clock.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pumpAndSettle();
}

void main() {
  // A file still cached from another test would never finish loading here.
  setUp(rootBundle.clear);

  for (final (name, theme) in <(String, ThemeData)>[
    ('light', buildLightAppTheme()),
    ('night', buildDarkAppTheme()),
  ]) {
    testWidgets('a round can be played and its result is kept, $name', (
      tester,
    ) async {
      final store = _MemoryResultsStore();
      await _pump(
        tester,
        loader: AssetLessonDocumentLoader(),
        store: store,
        theme: theme,
      );
      await _open(tester, 'Минулий час');

      final task = tester
          .widget<LessonExerciseScreen>(find.byType(LessonExerciseScreen))
          .tasks
          .single;
      final answer = task.options.singleWhere((option) => option.isCorrect);
      expect(find.text('Минулий час'), findsOneWidget);
      expect(
        find.text('“Писати”, минулий час. Яка форма підходить?'),
        findsOneWidget,
      );

      await tester.tap(find.text(answer.phrase!.text));
      await tester.pumpAndSettle();
      expect(find.text('Правильно'), findsOneWidget);
      expect(find.text(task.result.text), findsOneWidget);
      await tester.tap(find.text('Далі'));
      await tester.pumpAndSettle();
      expect(store.saved.keys, ['verb_forms_past']);

      await tester.tap(find.text('До вибору часу'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Найкращий результат: 1 із 1'),
        findsOneWidget,
      );
    });
  }

  testWidgets('a broken lesson shows a message instead of an empty screen', (
    tester,
  ) async {
    await _pump(tester, loader: _BrokenLoader(), store: _MemoryResultsStore());
    await _open(tester, 'Теперішній час');

    expect(find.byType(LessonExerciseScreen), findsNothing);
    expect(
      find.text('Не вдалося відкрити завдання. Спробуйте ще раз.'),
      findsOneWidget,
    );
  });
}
