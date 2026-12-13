import '../models/learning_bundle.dart';
import '../models/learning_context.dart';
import '../models/learning_word.dart';
import 'flashcard_session.dart';
import 'progress_snapshot.dart';

bool shouldRestoreEnabledFeature({
  required bool storedEnabled,
  required bool featureEnabled,
}) {
  return storedEnabled && featureEnabled;
}

bool shouldLoadAiWordContexts({
  required bool aiWordContextsEnabled,
  required bool featureEnabled,
  required Iterable<LearningWord> scopeWords,
}) {
  return aiWordContextsEnabled && featureEnabled && scopeWords.isNotEmpty;
}

LearningBundle mergeGeneratedContexts(
  LearningBundle bundle,
  Map<String, List<LearningContext>> contextsByWordId,
) {
  return bundle.copyWith(
    words: bundle.words
        .map((word) {
          final generatedContexts = contextsByWordId[word.wordId];
          if (generatedContexts == null || generatedContexts.isEmpty) {
            return word;
          }

          return word.copyWith(
            contexts: mergeWordContexts(word.contexts, generatedContexts),
          );
        })
        .toList(growable: false),
  );
}

List<LearningContext> mergeWordContexts(
  List<LearningContext> currentContexts,
  List<LearningContext> generatedContexts,
) {
  final seenContextIds = currentContexts
      .map((context) => context.contextId)
      .where((contextId) => contextId.trim().isNotEmpty)
      .toSet();
  final uniqueGeneratedContexts = generatedContexts
      .where((context) => seenContextIds.add(context.contextId))
      .toList(growable: false);

  if (uniqueGeneratedContexts.isEmpty) {
    return currentContexts;
  }

  return <LearningContext>[...uniqueGeneratedContexts, ...currentContexts];
}

/// Whether [context] can be shown in [languageCode]: curated contexts always
/// can (English falls back to Ukrainian), AI contexts only when they were
/// generated with a translation into that language.
bool isContextUsableIn(LearningContext context, String languageCode) {
  return !context.isAiGenerated || context.hasOwnTranslationFor(languageCode);
}

/// [words] without the AI contexts that have no translation for
/// [languageCode], so practice never shows an untranslated AI context.
List<LearningWord> wordsWithContextsFor(
  List<LearningWord> words,
  String languageCode,
) {
  return words
      .map((word) {
        final usableContexts = word.contexts
            .where((context) => isContextUsableIn(context, languageCode))
            .toList(growable: false);
        if (usableContexts.length == word.contexts.length) {
          return word;
        }
        return word.copyWith(contexts: usableContexts);
      })
      .toList(growable: false);
}

/// Words in [mode] that still need an AI context in [languageCode]: a word
/// with AI contexts only in another language is included again.
List<LearningWord> aiContextScopeWords(
  LearningBundle bundle,
  FlashcardDeckMode mode, {
  required String languageCode,
}) {
  final words = switch (mode) {
    FlashcardDeckMode.allWords => bundle.words,
    FlashcardDeckMode.withContexts => bundle.words,
    FlashcardDeckMode.needsReview =>
      bundle.words
          .where(
            (word) =>
                classifyWordLearningState(word) ==
                WordLearningState.needsReview,
          )
          .toList(growable: false),
  };

  return words
      .where(
        (word) => !word.contexts.any(
          (context) =>
              context.isAiGenerated &&
              context.hasOwnTranslationFor(languageCode),
        ),
      )
      .toList(growable: false);
}

List<LearningWord> aiPracticeTextScopeWords(
  List<LearningWord> words, {
  int limit = 12,
}) {
  if (words.isEmpty || limit <= 0) {
    return const <LearningWord>[];
  }

  final reviewWords = words
      .where(
        (word) =>
            classifyWordLearningState(word) == WordLearningState.needsReview,
      )
      .toList(growable: false);
  if (reviewWords.isNotEmpty) {
    return reviewWords.take(limit).toList(growable: false);
  }

  final newWords = words
      .where(
        (word) => classifyWordLearningState(word) == WordLearningState.unseen,
      )
      .toList(growable: false);
  if (newWords.isNotEmpty) {
    return newWords.take(limit).toList(growable: false);
  }

  return words.take(limit).toList(growable: false);
}
