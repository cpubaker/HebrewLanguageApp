import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/learning_word.dart';
import '../../../services/flashcard_session.dart';
import '../../../theme/app_theme.dart';
import '../practice_completion_card.dart';
import '../practice_header.dart';
import 'flashcard_deck_mode_section.dart';

class FlashcardEmptyState extends StatelessWidget {
  const FlashcardEmptyState({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final FlashcardDeckMode mode;
  final ValueChanged<FlashcardDeckMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).appTokens;
    final localizations = AppLocalizations.of(context);
    return ListView(
      padding: tokens.pagePadding.copyWith(bottom: 32),
      children: [
        PracticeHeader(
          title: localizations.flashcardsTitle,
          subtitle: localizations.flashcardsEmptySubtitle,
        ),
        FlashcardDeckModeSection(selectedMode: mode, onChanged: onChanged),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: tokens.elevatedSurface,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              Text(
                _emptyTitle(mode, localizations),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                _emptyBody(mode, localizations),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: tokens.secondaryText,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _emptyTitle(
    FlashcardDeckMode mode,
    AppLocalizations localizations,
  ) {
    switch (mode) {
      case FlashcardDeckMode.allWords:
        return localizations.flashcardsEmptyAllTitle;
      case FlashcardDeckMode.withContexts:
        return localizations.flashcardsEmptyContextsTitle;
      case FlashcardDeckMode.needsReview:
        return localizations.flashcardsEmptyReviewTitle;
    }
  }

  String _emptyBody(
    FlashcardDeckMode mode,
    AppLocalizations localizations,
  ) {
    switch (mode) {
      case FlashcardDeckMode.allWords:
        return localizations.flashcardsEmptyAllBody;
      case FlashcardDeckMode.withContexts:
        return localizations.flashcardsEmptyContextsBody;
      case FlashcardDeckMode.needsReview:
        return localizations.flashcardsEmptyReviewBody;
    }
  }
}

class FlashcardCompletedState extends StatelessWidget {
  const FlashcardCompletedState({
    super.key,
    required this.mode,
    required this.wordCount,
    required this.correctAnswers,
    required this.repeatAnswers,
    required this.reviewWordCount,
    this.repeatWords = const <LearningWord>[],
    this.remainingCount = 0,
    this.onContinue,
    required this.onRestartDeck,
    required this.onChanged,
  });

  final FlashcardDeckMode mode;
  final int wordCount;
  final int correctAnswers;
  final int repeatAnswers;
  final int reviewWordCount;
  final List<LearningWord> repeatWords;

  /// Cards not yet shown when the session was ended early.
  final int remainingCount;

  /// Set when the session was ended early: resumes the same deck.
  final VoidCallback? onContinue;
  final void Function([FlashcardDeckMode? mode]) onRestartDeck;
  final ValueChanged<FlashcardDeckMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).appTokens;
    final localizations = AppLocalizations.of(context);
    return ListView(
      padding: tokens.pagePadding.copyWith(bottom: 32),
      children: [
        PracticeHeader(
          title: localizations.flashcardsTitle,
          subtitle: onContinue != null
              ? localizations.flashcardsEndedSubtitle
              : localizations.flashcardsCompletedSubtitle,
        ),
        FlashcardDeckModeSection(selectedMode: mode, onChanged: onChanged),
        const SizedBox(height: 18),
        PracticeCompletionCard(
          badgeLabel: localizations.flashcardsDone,
          title: localizations.flashcardsCompletedTitle(wordCount),
          body: onContinue != null
              ? localizations.flashcardsEndedRemaining(remainingCount)
              : _completionBody(mode, reviewWordCount, localizations),
          stats: [
            PracticeCompletionStat(
              label: localizations.wordStatusKnown,
              value: correctAnswers,
              icon: Icons.check_rounded,
              accent: tokens.successAccent,
            ),
            PracticeCompletionStat(
              label: localizations.flashcardsRepeat,
              value: repeatAnswers,
              icon: Icons.refresh_rounded,
              accent: tokens.warningAccent,
            ),
          ],
          primaryAction: onContinue != null
              ? PracticeCompletionAction(
                  label: localizations.flashcardsContinue,
                  icon: Icons.play_arrow_rounded,
                  onPressed: onContinue!,
                )
              : PracticeCompletionAction(
                  label: localizations.flashcardsRestart,
                  icon: Icons.refresh_rounded,
                  onPressed: () => onRestartDeck(),
                ),
          secondaryAction: onContinue != null
              ? PracticeCompletionAction(
                  label: localizations.flashcardsRestart,
                  icon: Icons.refresh_rounded,
                  onPressed: () => onRestartDeck(),
                  style: PracticeCompletionActionStyle.outlined,
                )
              : mode != FlashcardDeckMode.needsReview && reviewWordCount > 0
              ? PracticeCompletionAction(
                  label: localizations.flashcardsGoToReview,
                  icon: Icons.rule_rounded,
                  onPressed: () => onRestartDeck(FlashcardDeckMode.needsReview),
                  style: PracticeCompletionActionStyle.outlined,
                )
              : null,
        ),
        if (repeatWords.isNotEmpty) ...[
          const SizedBox(height: 18),
          _RepeatWordsCard(words: repeatWords),
        ],
      ],
    );
  }

  String _completionBody(
    FlashcardDeckMode mode,
    int reviewWordCount,
    AppLocalizations localizations,
  ) {
    switch (mode) {
      case FlashcardDeckMode.allWords:
        if (reviewWordCount > 0) {
          return localizations.flashcardsCompletionAllWithReview(
            reviewWordCount,
          );
        }
        return localizations.flashcardsCompletionAll;
      case FlashcardDeckMode.withContexts:
        if (reviewWordCount > 0) {
          return localizations.flashcardsCompletionContextsWithReview(
            reviewWordCount,
          );
        }
        return localizations.flashcardsCompletionContexts;
      case FlashcardDeckMode.needsReview:
        return localizations.flashcardsCompletionReview;
    }
  }
}

/// Lists the words answered with "again" in the pass that just ended, so the
/// summary shows what to look at, not only how many.
class _RepeatWordsCard extends StatelessWidget {
  const _RepeatWordsCard({required this.words});

  final List<LearningWord> words;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;
    final localizations = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;

    return Container(
      key: const ValueKey('flashcards-repeat-words'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      decoration: BoxDecoration(
        color: tokens.elevatedSurface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            localizations.flashcardsRepeatWordsTitle(words.length),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (var index = 0; index < words.length; index++) ...[
            if (index > 0) Divider(height: 1, color: tokens.outlineSoft),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      words[index].translationFor(languageCode),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Text(
                      words[index].hebrew,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
