enum LessonExerciseType { choose, build }

/// A text written in every app language.
class LocalizedText {
  const LocalizedText(this.values);

  factory LocalizedText.fromJson(Object? json) {
    return LocalizedText(<String, String>{
      for (final entry in (json as Map<String, dynamic>).entries)
        entry.key: entry.value as String,
    });
  }

  final Map<String, String> values;

  String forLanguage(String languageCode) =>
      values[languageCode] ?? values['uk'] ?? '';
}

/// Hebrew text with its pronunciation.
class HebrewPhrase {
  const HebrewPhrase({required this.text, required this.pronunciation});

  factory HebrewPhrase.fromJson(Map<String, dynamic> json) {
    return HebrewPhrase(
      text: json['text'] as String,
      pronunciation: LocalizedText.fromJson(json['say']),
    );
  }

  final String text;
  final LocalizedText pronunciation;
}

/// An answer to choose: either Hebrew or a plain text in the app language.
class ExerciseOption {
  const ExerciseOption({this.phrase, this.label, this.isCorrect = false})
    : assert((phrase == null) != (label == null));

  factory ExerciseOption.fromJson(Map<String, dynamic> json) {
    final label = json['label'];
    return ExerciseOption(
      phrase: label == null ? HebrewPhrase.fromJson(json) : null,
      label: label == null ? null : LocalizedText.fromJson(label),
      isCorrect: json['correct'] == true,
    );
  }

  final HebrewPhrase? phrase;
  final LocalizedText? label;
  final bool isCorrect;
}

class LessonExercise {
  const LessonExercise({
    required this.id,
    required this.type,
    required this.prompt,
    required this.result,
    required this.meaning,
    required this.why,
    this.phrase,
    this.options = const <ExerciseOption>[],
    this.tiles = const <HebrewPhrase>[],
    this.alsoAccepted = const <String>[],
  });

  factory LessonExercise.fromJson(Map<String, dynamic> json) {
    final phrase = json['phrase'];
    final result = json['result'] as Map<String, dynamic>;
    List<Map<String, dynamic>> objects(String key) =>
        (json[key] as List<dynamic>? ?? const <dynamic>[])
            .cast<Map<String, dynamic>>();

    return LessonExercise(
      id: json['id'] as String,
      type: LessonExerciseType.values.byName(json['type'] as String),
      prompt: LocalizedText.fromJson(json['prompt']),
      phrase: phrase == null
          ? null
          : HebrewPhrase.fromJson(phrase as Map<String, dynamic>),
      options: objects(
        'options',
      ).map(ExerciseOption.fromJson).toList(growable: false),
      tiles: objects(
        'tiles',
      ).map(HebrewPhrase.fromJson).toList(growable: false),
      alsoAccepted: (json['also_accepted'] as List<dynamic>? ?? const [])
          .cast<String>(),
      result: HebrewPhrase.fromJson(result),
      meaning: LocalizedText.fromJson(result['meaning']),
      why: LocalizedText.fromJson(json['why']),
    );
  }

  final String id;
  final LessonExerciseType type;
  final LocalizedText prompt;

  /// Hebrew shown above the options. A gap is written as "___".
  final HebrewPhrase? phrase;
  final List<ExerciseOption> options;
  final List<HebrewPhrase> tiles;
  final List<String> alsoAccepted;
  final HebrewPhrase result;
  final LocalizedText meaning;
  final LocalizedText why;

  bool acceptsWords(Iterable<String> words) {
    final answer = words.join(' ');
    return answer == result.text || alsoAccepted.contains(answer);
  }
}
