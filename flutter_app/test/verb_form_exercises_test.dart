import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/models/learning_bundle.dart';
import 'package:hebrew_language_flutter/services/lesson_document_loader.dart';
import 'package:hebrew_language_flutter/services/verb_form_exercises.dart';
import 'package:hebrew_language_flutter/services/verb_forms.dart';

const _languages = <String, String>{
  'uk': 'assets/learning/input/verbs',
  'en': 'assets/learning/localized/en/verbs',
};

String _plain(String text) => text.replaceAll(RegExp('[\u0591-\u05C7]'), '');

/// Letters like ך take their usual shape once an ending follows them.
String _withoutFinalLetters(String text) => text
    .replaceAll('ך', 'כ')
    .replaceAll('ם', 'מ')
    .replaceAll('ן', 'נ')
    .replaceAll('ף', 'פ')
    .replaceAll('ץ', 'צ');

List<LessonEntry> _allLessons(String folder) => <LessonEntry>[
  for (final file in Directory(folder).listSync().whereType<File>())
    if (RegExp(r'[/\\]\d+_[^/\\]+\.md$').hasMatch(file.path))
      LessonEntry(
        assetPath: file.path.replaceAll(r'\', '/'),
        displayName: file.path,
      ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final loader = AssetLessonDocumentLoader();
  final verbsByLanguage = <String, Map<VerbTense, List<VerbForms>>>{};

  setUpAll(() async {
    for (final MapEntry(key: language, value: folder) in _languages.entries) {
      final lessons = _allLessons(folder);
      expect(lessons.length, greaterThan(500));
      verbsByLanguage[language] = <VerbTense, List<VerbForms>>{
        for (final tense in VerbTense.values)
          tense: <VerbForms>[
            for (final lesson in practiceVerbLessons(lessons, tense))
              VerbForms.fromLesson(
                verbLessonId(lesson),
                await loader.load(lesson.assetPath),
              ),
          ],
      };
    }
  });

  test('uses the common verbs and skips forms that are rare in speech', () {
    for (final verbs in verbsByLanguage.values) {
      expect(verbs[VerbTense.present], hasLength(43));
      expect(verbs[VerbTense.past], hasLength(43));
      expect(verbs[VerbTense.future], hasLength(42));
      final ids = verbs[VerbTense.future]!.map((verb) => verb.id);
      expect(ids, isNot(contains('14_say')));
      expect(ids, isNot(contains('02_be')));
    }
  });

  test('every verb and subject gives one right answer and two wrong ones', () {
    for (final MapEntry(key: language, value: verbs)
        in verbsByLanguage.entries) {
      for (final tense in VerbTense.values) {
        for (final verb in verbs[tense]!) {
          for (final subject in verbSubjects[tense]!) {
            final task = buildVerbFormExercise(
              verb: verb,
              tense: tense,
              subject: subject,
              languageCode: language,
              random: Random(7),
            );
            final reason = '$language ${task.id}';
            final options = task.options.map((option) => option.phrase!);

            expect(task.options, hasLength(3), reason: reason);
            expect(
              task.options.where((option) => option.isCorrect),
              hasLength(1),
              reason: reason,
            );
            expect(
              options.map((option) => option.text).toSet(),
              hasLength(3),
              reason: reason,
            );
            expect(
              options
                  .map((option) => option.pronunciation.forLanguage(language))
                  .toSet(),
              hasLength(3),
              reason: reason,
            );
            for (final index in subject.avoid) {
              expect(
                options.map((option) => option.text),
                isNot(contains(verb.byTense[tense]![index].text)),
                reason: reason,
              );
            }
            for (final text in <String>[
              task.prompt.forLanguage(language),
              task.meaning.forLanguage(language),
              task.why.forLanguage(language),
            ]) {
              expect(text, isNotEmpty, reason: reason);
              expect(text, isNot(contains('{')), reason: reason);
            }
          }
        }
      }
    }
  });

  test('the explanations are true for every verb', () {
    for (final MapEntry(key: language, value: verbs)
        in verbsByLanguage.entries) {
      final isUkrainian = language == 'uk';
      void check(VerbForms verb, String form, Pattern pattern) {
        expect(form, matches(pattern), reason: '$language ${verb.id}');
      }

      for (final verb in verbs[VerbTense.present]!) {
        final forms = verb.byTense[VerbTense.present]!;
        check(verb, _plain(forms[2].text), RegExp(r'ים$'));
        check(verb, _plain(forms[3].text), RegExp(r'ות$'));
      }

      for (final verb in verbs[VerbTense.past]!) {
        final forms = verb.byTense[VerbTense.past]!;
        final say = forms.map((form) => form.pronunciation).toList();
        check(verb, say[0], RegExp(isUkrainian ? r'ті$' : r'ti$'));
        check(verb, say[2], RegExp(isUkrainian ? r'та$' : r'ta$'));
        check(verb, say[3], RegExp(isUkrainian ? r'т$' : r't$'));
        check(verb, say[6], RegExp(isUkrainian ? r'ну$' : r'nu$'));
        check(verb, say[7], RegExp(isUkrainian ? r'тéм$' : r'tém$'));
        check(verb, say[9], RegExp(isUkrainian ? r'[уý]$' : r'[uú]$'));
        expect(forms[0].text, forms[1].text, reason: verb.id);

        final he = _withoutFinalLetters(_plain(forms[4].text));
        final she = _plain(forms[5].text);
        expect(
          she,
          he.endsWith('ה') ? '${he.substring(0, he.length - 1)}תה' : '$heה',
          reason: verb.id,
        );
      }

      for (final verb in verbs[VerbTense.future]!) {
        final forms = verb.byTense[VerbTense.future]!
            .map((form) => _plain(form.text))
            .toList();
        check(verb, forms[0], RegExp('^א'));
        check(verb, forms[1], RegExp('^ת.*[^י]\$'));
        check(verb, forms[2], RegExp('^ת.*י\$'));
        check(verb, forms[3], RegExp('^י'));
        check(verb, forms[4], RegExp('^ת'));
        expect(forms[4], forms[1], reason: verb.id);
        check(verb, forms[5], RegExp('^נ'));
        check(verb, forms[6], RegExp('^ת.*ו\$'));
        check(verb, forms[8], RegExp('^י.*ו\$'));
      }
    }
  });

  test('"she" in the past is explained by the real difference from "he"', () {
    String whyFor(String verbId) => buildVerbFormExercise(
      verb: verbsByLanguage['uk']![VerbTense.past]!.firstWhere(
        (verb) => verb.id == verbId,
      ),
      tense: VerbTense.past,
      subject: verbSubjects[VerbTense.past]!.firstWhere(
        (subject) => subject.form == 5,
      ),
      languageCode: 'uk',
      random: Random(1),
    ).why.forLanguage('uk');

    expect(whyFor('26_buy'), contains('ще ת'));
    expect(whyFor('21_write'), contains('додається ה'));
  });

  test('a round has ten different verbs and covers every subject', () {
    for (final tense in VerbTense.values) {
      final tasks = buildVerbFormExercises(
        verbs: verbsByLanguage['uk']![tense]!,
        tense: tense,
        languageCode: 'uk',
        random: Random(3),
      );
      expect(tasks, hasLength(verbFormTaskCount));
      expect(
        tasks
            .map((task) => task.id.replaceFirst(RegExp(r'_[a-z]+_\d$'), ''))
            .toSet(),
        hasLength(verbFormTaskCount),
      );
      expect(
        tasks
            .map((task) => task.result.text.split(' ').first)
            .toSet()
            .containsAll(
              verbSubjects[tense]!.map((subject) => subject.pronoun.text),
            ),
        isTrue,
      );
    }
  });
}
