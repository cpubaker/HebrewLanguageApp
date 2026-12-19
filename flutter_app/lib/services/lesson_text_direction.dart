import 'dart:ui' show TextDirection;

const _leftToRightMark = '\u200E';
const _rightToLeftMark = '\u200F';

/// Separators between two Hebrew forms, such as "he / she".
final _hebrewPairSeparatorPattern = RegExp(
  r'(?<=[\u0590-\u05FF?!.\u200F]) ([/–→]) (?=[\u0590-\u05FF])',
);

/// Punctuation that belongs to the Hebrew word before it.
final _hebrewPunctuationPattern = RegExp(
  r'(?<=[\u0590-\u05FF])(?:[?!]+|\.{3})',
);

TextDirection resolveLessonTextDirection(String text) {
  for (final rune in text.runes) {
    final character = String.fromCharCode(rune);
    if (containsHebrewText(character)) {
      return TextDirection.rtl;
    }

    if (containsLatinOrCyrillicText(character)) {
      return TextDirection.ltr;
    }
  }

  return TextDirection.ltr;
}

TextDirection preferredLessonTextDirectionForDisplay(String text) {
  if (hasMixedLessonScriptContent(text)) {
    return TextDirection.ltr;
  }

  return resolveLessonTextDirection(text);
}

bool containsHebrewText(String text) {
  return RegExp(r'[\u0590-\u05FF]').hasMatch(text);
}

bool containsLatinOrCyrillicText(String text) {
  return RegExp(r'[A-Za-z\u0400-\u04FF]').hasMatch(text);
}

bool hasMixedLessonScriptContent(String text) {
  return containsHebrewText(text) && containsLatinOrCyrillicText(text);
}

String prepareBidirectionalLessonText(String text) {
  if (!hasMixedLessonScriptContent(text)) {
    return text;
  }

  final separatorPattern = RegExp(r'\s+—\s+');
  final segments = text.split(separatorPattern);
  if (segments.length <= 1) {
    return _keepHebrewPairsInReadingOrder(text);
  }

  return segments.map(_wrapWithDirectionalIsolate).join(' — ');
}

/// Keeps pairs of Hebrew forms in the same left-to-right order as the
/// transliteration and translation after them. Without the marks the whole
/// pair is one right-to-left run, so the second form is shown first.
String _keepHebrewPairsInReadingOrder(String text) {
  return text
      .replaceAllMapped(
        _hebrewPunctuationPattern,
        (match) => '${match[0]}$_rightToLeftMark',
      )
      .replaceAllMapped(
        _hebrewPairSeparatorPattern,
        (match) => ' $_leftToRightMark${match[1]}$_leftToRightMark ',
      );
}

String _wrapWithDirectionalIsolate(String text) {
  final direction = resolveLessonTextDirection(text);
  final isolateStart = direction == TextDirection.rtl ? '\u2067' : '\u2066';
  return '$isolateStart$text\u2069';
}
