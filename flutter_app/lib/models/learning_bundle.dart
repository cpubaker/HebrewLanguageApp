import 'learning_word.dart';
import 'lesson_progress_key.dart';

class LessonEntry {
  const LessonEntry({
    required this.assetPath,
    required this.displayName,
    this.sortOrder,
    this.lessonId,
    this.sectionId,
    this.sectionLabel,
    this.aliases = const <String>[],
    this.relatedIds = const <String>[],
    this.localizedTitles = const <String, String>{},
  });

  final String assetPath;
  final String displayName;
  final int? sortOrder;
  final String? lessonId;
  final String? sectionId;
  final String? sectionLabel;
  final List<String> aliases;
  final List<String> relatedIds;

  /// Titles from lesson metadata by language code, for languages other than
  /// the Ukrainian source. Used before the lesson document itself is loaded.
  final Map<String, String> localizedTitles;

  String get progressKey =>
      lessonProgressKey(assetPath: assetPath, lessonId: lessonId);
}

class LearningBundle {
  const LearningBundle({
    required this.words,
    required this.guideLessons,
    required this.verbLessons,
    required this.readingLessons,
    this.hasFullWordContexts = true,
  });

  final List<LearningWord> words;
  final List<LessonEntry> guideLessons;
  final List<LessonEntry> verbLessons;
  final List<LessonEntry> readingLessons;
  final bool hasFullWordContexts;

  LearningBundle copyWith({
    List<LearningWord>? words,
    List<LessonEntry>? guideLessons,
    List<LessonEntry>? verbLessons,
    List<LessonEntry>? readingLessons,
    bool? hasFullWordContexts,
  }) {
    return LearningBundle(
      words: words ?? this.words,
      guideLessons: guideLessons ?? this.guideLessons,
      verbLessons: verbLessons ?? this.verbLessons,
      readingLessons: readingLessons ?? this.readingLessons,
      hasFullWordContexts: hasFullWordContexts ?? this.hasFullWordContexts,
    );
  }
}
