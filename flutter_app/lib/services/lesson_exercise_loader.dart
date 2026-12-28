import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/lesson_exercise.dart';

abstract class LessonExerciseLoader {
  /// Returns an empty list when the lesson has no exercises.
  Future<List<LessonExercise>> load(String lessonAssetPath);
}

class AssetLessonExerciseLoader implements LessonExerciseLoader {
  const AssetLessonExerciseLoader({this.assetBundle});

  final AssetBundle? assetBundle;

  @override
  Future<List<LessonExercise>> load(String lessonAssetPath) async {
    final String content;
    try {
      content = await (assetBundle ?? rootBundle).loadString(
        exerciseAssetPath(lessonAssetPath),
      );
    } on FlutterError {
      return const <LessonExercise>[];
    }

    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      return (json['tasks'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(LessonExercise.fromJson)
          .toList(growable: false);
    } on Object catch (error) {
      debugPrint('Ignoring exercises for $lessonAssetPath: $error');
      return const <LessonExercise>[];
    }
  }
}

String exerciseAssetPath(String lessonAssetPath) {
  return lessonAssetPath
      .replaceFirst('/guide/', '/exercises/')
      .replaceFirst(RegExp(r'\.md$'), '.json');
}
