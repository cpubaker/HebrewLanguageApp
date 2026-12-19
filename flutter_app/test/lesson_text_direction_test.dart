import 'dart:ui' show TextDirection;

import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/services/lesson_text_direction.dart';

void main() {
  test('resolves direction from first strong lesson script', () {
    expect(resolveLessonTextDirection('יוסי קם בבוקר.'), TextDirection.rtl);
    expect(resolveLessonTextDirection('Український текст'), TextDirection.ltr);
    expect(resolveLessonTextDirection('English text'), TextDirection.ltr);
    expect(resolveLessonTextDirection('1234'), TextDirection.ltr);
  });

  test('prefers left-to-right display for mixed lesson scripts', () {
    expect(
      preferredLessonTextDirectionForDisplay('אות ב всередині слова'),
      TextDirection.ltr,
    );
    expect(
      preferredLessonTextDirectionForDisplay('בוקר טוב'),
      TextDirection.rtl,
    );
  });

  test('detects Hebrew and mixed lesson script content', () {
    expect(containsHebrewText('שלום'), isTrue);
    expect(containsHebrewText('shalom'), isFalse);
    expect(hasMixedLessonScriptContent('שלום shalom'), isTrue);
    expect(hasMixedLessonScriptContent('שלום'), isFalse);
  });

  test('wraps mixed em dash segments with directional isolates', () {
    final prepared = prepareBidirectionalLessonText('אות א — як alef');

    expect(prepared, startsWith('\u2067אות א\u2069'));
    expect(prepared, contains(' — '));
    expect(prepared, endsWith('\u2066як alef\u2069'));
  });

  test('keeps pairs of Hebrew forms in left-to-right order', () {
    expect(
      prepareBidirectionalLessonText('קורא / קוראת – корé / корéт'),
      'קורא \u200E/\u200E קוראת – корé / корéт',
    );
    expect(
      prepareBidirectionalLessonText('Форми: גדול – גדולה'),
      'Форми: גדול \u200E–\u200E גדולה',
    );
  });

  test('keeps punctuation with the Hebrew word before it', () {
    expect(
      prepareBidirectionalLessonText('מה זה? – ма зе? – що це?'),
      'מה זה?\u200F – ма зе? – що це?',
    );
    expect(
      prepareBidirectionalLessonText('בא? / באה? – ба? / баá?'),
      'בא?\u200F \u200E/\u200E באה?\u200F – ба? / баá?',
    );
  });

  test('keeps commas inside a Hebrew sentence right-to-left', () {
    const text = 'אם יהיה זמן, אבוא – якщо буде час, прийду';

    expect(prepareBidirectionalLessonText(text), text);
  });

  test('leaves mixed text without em dash separator unchanged', () {
    const text = 'אות א всередині речення';

    expect(prepareBidirectionalLessonText(text), text);
  });
}
