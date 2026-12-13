import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/models/learning_context.dart';
import 'package:hebrew_language_flutter/models/learning_word.dart';

LearningWord _word({String ukrainian = 'дім', String english = 'home'}) {
  return LearningWord(
    wordId: 'home',
    hebrew: 'בַּיִת',
    english: english,
    ukrainian: ukrainian,
    transcription: 'bayit',
    correct: 0,
    wrong: 0,
  );
}

void main() {
  group('LearningWord.translationFor', () {
    test('uses Ukrainian for uk and English for en', () {
      final word = _word();

      expect(word.translationFor('uk'), 'дім');
      expect(word.translationFor('en'), 'home');
    });

    test('falls back to Ukrainian when English is empty', () {
      expect(_word(english: '  ').translationFor('en'), 'дім');
    });
  });

  group('LearningContext.translationFor', () {
    test('reads translation_en from JSON and picks it for en', () {
      final context = LearningContext.fromJson(<String, dynamic>{
        'id': 'ctx_1',
        'hebrew': 'הַכֶּלֶב רָץ',
        'translation': 'Собака біжить',
        'translation_en': 'The dog is running',
      });

      expect(context.translationFor('uk'), 'Собака біжить');
      expect(context.translationFor('en'), 'The dog is running');
      expect(context.toJson()['translation_en'], 'The dog is running');
    });

    test('falls back to Ukrainian when translation_en is missing', () {
      final context = LearningContext.fromJson(<String, dynamic>{
        'id': 'ctx_2',
        'hebrew': 'שָׁלוֹם',
        'translation': 'Привіт',
      });

      expect(context.translationFor('en'), 'Привіт');
      expect(context.toJson().containsKey('translation_en'), isFalse);
    });
  });
}
