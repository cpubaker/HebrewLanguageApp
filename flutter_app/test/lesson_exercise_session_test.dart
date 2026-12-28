import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/models/lesson_exercise.dart';
import 'package:hebrew_language_flutter/services/lesson_exercise_loader.dart';
import 'package:hebrew_language_flutter/services/lesson_exercise_results_store.dart';
import 'package:hebrew_language_flutter/services/lesson_exercise_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

LessonExercise _task(String id) => LessonExercise(
  id: id,
  type: LessonExerciseType.build,
  prompt: const LocalizedText({'uk': 'p'}),
  result: const HebrewPhrase(
    text: 'א ב',
    pronunciation: LocalizedText({'uk': 'a b'}),
  ),
  meaning: const LocalizedText({'uk': 'm'}),
  why: const LocalizedText({'uk': 'w'}),
  alsoAccepted: const ['ב א'],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LessonExerciseSession', () {
    test('a wrong task comes back once and does not count as first try', () {
      final session = LessonExerciseSession([_task('a'), _task('b')]);

      session.submit(isCorrect: false);
      session.next();
      expect(session.current.id, 'b');
      session.submit(isCorrect: true);
      session.next();

      expect(session.isRetry, isTrue);
      expect(session.current.id, 'a');
      session.submit(isCorrect: false);
      session.next();

      expect(session.isFinished, isTrue);
      expect(session.firstTryCorrect, 1);
    });

    test('only the first answer to a task counts', () {
      final session = LessonExerciseSession([_task('a')]);

      session.submit(isCorrect: false);
      session.submit(isCorrect: true);

      expect(session.firstTryCorrect, 0);
      expect(session.queueLength, 2);
    });

    test('does not move on before an answer', () {
      final session = LessonExerciseSession([_task('a')])..next();

      expect(session.position, 0);
    });
  });

  test('accepts the listed word orders only', () {
    final task = _task('a');

    expect(task.acceptsWords(['א', 'ב']), isTrue);
    expect(task.acceptsWords(['ב', 'א']), isTrue);
    expect(task.acceptsWords(['א']), isFalse);
  });

  group('results store', () {
    const store = SharedPreferencesLessonExerciseResultsStore();

    test('keeps the best result per lesson', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      await store.saveIfBest(
        'one',
        const LessonExerciseResult(correct: 4, total: 5),
      );
      final kept = await store.saveIfBest(
        'one',
        const LessonExerciseResult(correct: 2, total: 5),
      );

      expect(kept.correct, 4);
      expect((await store.load('one'))?.correct, 4);
      expect(await store.load('two'), isNull);
    });

    test('ignores damaged data', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'guide_exercise_results': '{broken',
      });

      expect(await store.load('one'), isNull);
    });
  });

  test('every exercise file loads from the app assets', () async {
    final files = Directory(
      'assets/learning/input/exercises',
    ).listSync().whereType<File>().where((file) => file.path.endsWith('.json'));
    expect(files, isNotEmpty);

    for (final file in files) {
      final name = file.uri.pathSegments.last.replaceFirst('.json', '.md');
      final tasks = await const AssetLessonExerciseLoader().load(
        'assets/learning/input/guide/$name',
      );
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

      expect(tasks, hasLength((json['tasks'] as List).length), reason: name);
    }
  });

  test('a lesson without exercises gives an empty list', () async {
    expect(
      await const AssetLessonExerciseLoader().load(
        'assets/learning/input/guide/01_intro_alphabet.md',
      ),
      isEmpty,
    );
  });
}
