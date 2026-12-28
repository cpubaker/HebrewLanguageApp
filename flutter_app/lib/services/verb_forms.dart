import '../models/learning_bundle.dart';
import '../models/lesson_document.dart';

enum VerbTense { present, past, future }

/// One form from a verb lesson: Hebrew and its pronunciation.
class VerbForm {
  const VerbForm(this.text, this.pronunciation);

  final String text;
  final String pronunciation;
}

/// All forms of one verb, in the order fixed by
/// `assets/learning/input/verbs/AGENTS.md`.
class VerbForms {
  const VerbForms({
    required this.id,
    required this.title,
    required this.infinitive,
    required this.byTense,
  });

  /// Reads a verb lesson. The sections and their lines have the same order in
  /// every language, so the text of the headings does not matter.
  factory VerbForms.fromLesson(String id, LessonDocument document) {
    final sections = <List<VerbForm>>[];
    for (final rawLine in document.body.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('## ')) {
        sections.add(<VerbForm>[]);
        continue;
      }
      final match = _formLine.firstMatch(line);
      if (match != null && sections.isNotEmpty) {
        sections.last.add(VerbForm(match.group(1)!.trim(), match.group(2)!));
      }
    }

    if (sections.length < 4 ||
        sections[0].isEmpty ||
        sections[1].length != 4 ||
        sections[2].length != 10 ||
        sections[3].length != 9) {
      throw FormatException('Unexpected verb forms in $id');
    }

    return VerbForms(
      id: id,
      title: document.title.split(';').first.trim(),
      infinitive: sections[0].first,
      byTense: <VerbTense, List<VerbForm>>{
        VerbTense.present: sections[1],
        VerbTense.past: sections[2],
        VerbTense.future: sections[3],
      },
    );
  }

  static final RegExp _formLine = RegExp(
    r'^- (?:.*: )?([\u0590-\u05FF][^()]*)\(([^()]+)\)$',
  );

  final String id;
  final String title;
  final VerbForm infinitive;
  final Map<VerbTense, List<VerbForm>> byTense;
}

String verbLessonId(LessonEntry lesson) =>
    lesson.assetPath.split('/').last.replaceFirst('.md', '');

/// The most common verbs open the verb section. Those whose forms in [tense]
/// are rare in speech are left out.
List<LessonEntry> practiceVerbLessons(
  List<LessonEntry> lessons,
  VerbTense tense,
) {
  const lastCommonVerb = 45;
  const rarelyUsed = <String>{'02_be', '16_tell'};
  const rarelyUsedInFuture = <String>{'14_say'};

  return lessons
      .where((lesson) {
        final id = verbLessonId(lesson);
        final number = int.tryParse(id.split('_').first);
        return number != null &&
            number <= lastCommonVerb &&
            !rarelyUsed.contains(id) &&
            !(tense == VerbTense.future && rarelyUsedInFuture.contains(id));
      })
      .toList(growable: false);
}
