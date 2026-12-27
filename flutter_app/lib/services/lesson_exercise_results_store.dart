import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class LessonExerciseResult {
  const LessonExerciseResult({required this.correct, required this.total});

  /// Tasks answered correctly on the first try.
  final int correct;
  final int total;

  /// A result for another number of tasks belongs to an older version of the
  /// exercises, so the new one replaces it.
  bool isBetterThan(LessonExerciseResult? other) =>
      other == null || other.total != total || correct > other.correct;
}

abstract class LessonExerciseResultsStore {
  Future<LessonExerciseResult?> load(String lessonKey);

  /// Keeps the best result and returns it.
  Future<LessonExerciseResult> saveIfBest(
    String lessonKey,
    LessonExerciseResult result,
  );
}

class SharedPreferencesLessonExerciseResultsStore
    implements LessonExerciseResultsStore {
  const SharedPreferencesLessonExerciseResultsStore();

  static const String _storageKey = 'guide_exercise_results';

  @override
  Future<LessonExerciseResult?> load(String lessonKey) async {
    final prefs = await SharedPreferences.getInstance();
    return _decode(prefs.getString(_storageKey))[lessonKey];
  }

  @override
  Future<LessonExerciseResult> saveIfBest(
    String lessonKey,
    LessonExerciseResult result,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final results = _decode(prefs.getString(_storageKey));
    final previous = results[lessonKey];
    if (!result.isBetterThan(previous)) {
      return previous!;
    }

    results[lessonKey] = result;
    await prefs.setString(
      _storageKey,
      jsonEncode(<String, Object>{
        for (final entry in results.entries)
          entry.key: <String, int>{
            'correct': entry.value.correct,
            'total': entry.value.total,
          },
      }),
    );
    return result;
  }

  Map<String, LessonExerciseResult> _decode(String? raw) {
    final results = <String, LessonExerciseResult>{};
    if (raw == null || raw.isEmpty) {
      return results;
    }

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in json.entries) {
        final value = entry.value;
        if (value is! Map<String, dynamic>) {
          continue;
        }
        final correct = value['correct'];
        final total = value['total'];
        if (correct is int && total is int) {
          results[entry.key] = LessonExerciseResult(
            correct: correct,
            total: total,
          );
        }
      }
    } on Object catch (error) {
      debugPrint('Ignoring saved exercise results: $error');
    }
    return results;
  }
}
