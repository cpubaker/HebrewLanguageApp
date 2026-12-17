import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hebrew_language_flutter/services/retired_word_progress.dart';
import 'package:hebrew_language_flutter/services/word_progress_store.dart';

const String _indexKey = 'learning_word_progress_index';
const String _entryPrefix = 'learning_word_progress_word_';

void _seed(Map<String, Map<String, Object?>> entries) {
  SharedPreferences.setMockInitialValues(<String, Object>{
    _indexKey: entries.keys.toList(),
    for (final entry in entries.entries)
      '$_entryPrefix${entry.key}': jsonEncode(entry.value),
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moves progress when only the removed duplicate was studied', () async {
    _seed(<String, Map<String, Object?>>{
      'word_top625_chair': <String, Object?>{
        'correct': 3,
        'wrong': 0,
        'last_reviewed_at': '2026-12-01T10:00:00',
        'last_review_correct': true,
        'writing_correct': 2,
      },
    });

    final progress = await SharedPreferencesWordProgressStore().load();

    expect(progress.keys, <String>['word_chair']);
    expect(progress['word_chair']!.correct, 3);
    expect(progress['word_chair']!.lastReviewCorrect, isTrue);
    expect(progress['word_chair']!.writingCorrect, 2);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(_indexKey), <String>['word_chair']);
    expect(prefs.getString('${_entryPrefix}word_top625_chair'), isNull);
  });

  test('adds both results once and keeps other words intact', () async {
    _seed(<String, Map<String, Object?>>{
      'word_chair': <String, Object?>{
        'correct': 2,
        'wrong': 1,
        'last_reviewed_at': '2026-12-05T10:00:00',
        'last_review_correct': false,
      },
      'word_dog': <String, Object?>{'correct': 7, 'wrong': 0},
      'word_top625_chair': <String, Object?>{
        'correct': 3,
        'wrong': 1,
        'last_correct': '2026-12-01T10:00:00',
        'last_reviewed_at': '2026-12-01T10:00:00',
        'last_review_correct': true,
      },
    });

    await SharedPreferencesWordProgressStore().load();
    final progress = await SharedPreferencesWordProgressStore().load();

    expect(progress.keys, unorderedEquals(<String>['word_chair', 'word_dog']));
    expect(progress['word_chair']!.correct, 5);
    expect(progress['word_chair']!.wrong, 2);
    expect(progress['word_chair']!.lastReviewedAt, '2026-12-05T10:00:00');
    expect(progress['word_chair']!.lastCorrect, '2026-12-01T10:00:00');
    expect(progress['word_chair']!.lastReviewCorrect, isFalse);
    expect(progress['word_dog']!.correct, 7);
  });

  test('a newer manual mark wins over older counters', () async {
    _seed(<String, Map<String, Object?>>{
      'word_chair': <String, Object?>{
        'correct': 1,
        'wrong': 4,
        'last_reviewed_at': '2026-12-01T10:00:00',
        'last_review_correct': false,
      },
      'word_top625_chair': <String, Object?>{
        'correct': 0,
        'wrong': 0,
        'last_reviewed_at': '2026-12-05T10:00:00',
        'last_review_correct': true,
      },
    });

    final progress = await SharedPreferencesWordProgressStore().load();

    expect(progress['word_chair']!.correct, 0);
    expect(progress['word_chair']!.wrong, 0);
    expect(progress['word_chair']!.lastReviewCorrect, isTrue);
  });

  test('retired ids are gone from the vocabulary and targets exist', () {
    final words =
        jsonDecode(
              File(
                'assets/learning/input/hebrew_words.json',
              ).readAsStringSync(),
            )
            as List<dynamic>;
    final ids = words
        .map((word) => (word as Map<String, dynamic>)['word_id'] as String)
        .toSet();

    expect(ids.intersection(retiredWordIds.keys.toSet()), isEmpty);
    expect(ids.containsAll(retiredWordIds.values), isTrue);
  });
}
