import 'word_progress_store.dart';

/// Duplicate vocabulary entries that were merged into another word.
///
/// Maps the removed `word_id` to the one that stays in `hebrew_words.json`.
/// Keep the rows: a user may update from any older version of the app.
const Map<String, String> retiredWordIds = <String, String>{
  'word_freq2k_brain': 'word_brain',
  'word_freq2k_cherry': 'word_cherry',
  'word_freq2k_cough': 'word_cough',
  'word_freq2k_cousin_f': 'word_unknown_56',
  'word_freq2k_cousin_m': 'word_unknown_57',
  'word_freq2k_dangerous': 'word_dangerous',
  'word_freq2k_dirty': 'word_dirty',
  'word_freq2k_famous': 'word_famous',
  'word_freq2k_gray': 'word_color_gray',
  'word_freq2k_green': 'word_color_green',
  'word_freq2k_height': 'word_height',
  'word_freq2k_hen': 'word_chicken',
  'word_freq2k_length': 'word_length',
  'word_freq2k_leumat': 'word_compared_with',
  'word_freq2k_lung': 'word_lung',
  'word_freq2k_pharmacy': 'word_unknown_7',
  'word_freq2k_real': 'word_true',
  'word_freq2k_reason': 'word_reason',
  'word_freq2k_rice': 'word_rice',
  'word_freq2k_root': 'word_root',
  'word_freq2k_shirt': 'word_shirt',
  'word_freq2k_special': 'word_special',
  'word_freq2k_stav': 'word_autumn',
  'word_freq2k_we': 'word_top625_we',
  'word_freq2k_wet': 'word_wet',
  'word_top625_1st': 'word_top625_first',
  'word_top625_box': 'word_box',
  'word_top625_chair': 'word_chair',
  'word_unknown_118': 'word_ladder',
  'word_unknown_120': 'word_pilot',
  'word_unknown_127': 'word_mattress',
  'word_unknown_143': 'word_cucumber',
  'word_unknown_246': 'word_neck',
  'word_unknown_31': 'word_jam',
};

/// Combines the progress of a removed duplicate with that of the kept word.
StoredWordProgress mergeRetiredWordProgress({
  required StoredWordProgress kept,
  required StoredWordProgress retired,
}) {
  final newerReview = _newer(_reviewTime(retired), _reviewTime(kept))
      ? retired
      : kept;
  // Marking a word by hand resets its counters, so a newer mark wins.
  final newerIsManualMark =
      newerReview.correct + newerReview.wrong == 0 &&
      newerReview.lastReviewCorrect != null;

  return StoredWordProgress(
    wordId: kept.wordId,
    correct: newerIsManualMark ? 0 : kept.correct + retired.correct,
    wrong: newerIsManualMark ? 0 : kept.wrong + retired.wrong,
    lastCorrect: _latest(kept.lastCorrect, retired.lastCorrect),
    lastReviewedAt: _latest(kept.lastReviewedAt, retired.lastReviewedAt),
    lastReviewCorrect:
        newerReview.lastReviewCorrect ??
        kept.lastReviewCorrect ??
        retired.lastReviewCorrect,
    writingCorrect: kept.writingCorrect + retired.writingCorrect,
    writingWrong: kept.writingWrong + retired.writingWrong,
    writingLastCorrect: _latest(
      kept.writingLastCorrect,
      retired.writingLastCorrect,
    ),
  );
}

String? _reviewTime(StoredWordProgress progress) =>
    progress.lastReviewedAt ?? progress.lastCorrect;

String? _latest(String? first, String? second) =>
    _newer(second, first) ? second : first;

bool _newer(String? candidate, String? current) {
  final candidateTime = DateTime.tryParse(candidate ?? '');
  if (candidateTime == null) {
    return false;
  }

  final currentTime = DateTime.tryParse(current ?? '');
  return currentTime == null || candidateTime.isAfter(currentTime);
}
