import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/learning_word.dart';
import '../services/audio_playback_awareness.dart';
import '../services/flashcard_session.dart';
import '../services/learning_audio_controller.dart';
import '../services/learning_audio_player.dart';
import '../theme/app_theme.dart';
import 'audio_playback_feedback.dart';
import 'widgets/flashcards/flashcard_answer_reveal.dart';
import 'widgets/flashcards/flashcard_context_panel.dart';
import 'widgets/flashcards/flashcard_progress_strip.dart';
import 'widgets/flashcards/flashcard_prompt_panel.dart';
import 'widgets/flashcards/flashcard_states.dart';
import 'widgets/practice_audio_button.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({
    super.key,
    required this.words,
    required this.onWordProgressChanged,
    this.initialDeckMode = FlashcardDeckMode.allWords,
    this.deckRequestToken = 0,
    this.audioPlayerFactory,
    this.audioPlaybackAwareness = const NoopAudioPlaybackAwareness(),
  });

  final List<LearningWord> words;
  final WordProgressCallback onWordProgressChanged;
  final FlashcardDeckMode initialDeckMode;
  final int deckRequestToken;
  final CreateLearningAudioPlayer? audioPlayerFactory;
  final AudioPlaybackAwareness audioPlaybackAwareness;

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  static const double _swipeVelocityThreshold = 325;

  late final FlashcardSession _session;
  late final LearningAudioController _audioController = LearningAudioController(
    audioPlayerFactory:
        widget.audioPlayerFactory ?? createAssetLearningAudioPlayer,
  )..addListener(_handleAudioStateChanged);

  FlashcardCard? _currentCard;
  FlashcardAnswerResult? _currentAnswer;
  double _slideDirection = 1;

  /// True after the learner taps Finish: the summary shows over the deck
  /// until they continue or restart.
  bool _endedEarly = false;

  @override
  void initState() {
    super.initState();
    _session = FlashcardSession(widget.words, deckMode: widget.initialDeckMode);
    _moveToNextCard();
  }

  @override
  void didUpdateWidget(covariant FlashcardsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deckRequestToken != widget.deckRequestToken) {
      _session.resetDeck(mode: widget.initialDeckMode);
      _moveToNextCard();
    }
  }

  @override
  void dispose() {
    _audioController
      ..removeListener(_handleAudioStateChanged)
      ..dispose();
    super.dispose();
  }

  void _moveToNextCard() {
    final nextCard = _session.nextCard();
    setState(() {
      _endedEarly = false;
      _currentCard = nextCard;
      _currentAnswer = null;
    });
    unawaited(_syncWordAudio(nextCard?.word));
  }

  void _answerCard(bool known) {
    setState(() {
      _currentAnswer = _session.answerCard(known);
      _slideDirection = known ? 1 : -1;
    });

    final answer = _currentAnswer;
    if (answer != null) {
      widget.onWordProgressChanged(answer.word);
    }
  }

  void _changeDeckMode(FlashcardDeckMode mode) {
    // Re-selecting the current mode changes nothing. Advancing here would
    // skip a pending card that the summary is still holding.
    if (mode == _session.deckMode) {
      return;
    }
    _session.setDeckMode(mode);
    final nextCard = _session.nextCard();
    setState(() {
      _endedEarly = false;
      _currentCard = nextCard;
      _currentAnswer = null;
      _slideDirection = 1;
    });
    unawaited(_syncWordAudio(nextCard?.word));
  }

  void _handleCardSwipe(DragEndDetails details) {
    if (_currentCard == null || _currentAnswer != null) {
      return;
    }

    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < _swipeVelocityThreshold) {
      return;
    }

    _answerCard(velocity > 0);
  }

  void _restartDeck([FlashcardDeckMode? mode]) {
    _session.resetDeck(mode: mode ?? _session.deckMode);
    final nextCard = _session.nextCard();
    setState(() {
      _endedEarly = false;
      _currentCard = nextCard;
      _currentAnswer = null;
      _slideDirection = 1;
    });
    unawaited(_syncWordAudio(nextCard?.word));
  }

  void _endSession() {
    setState(() => _endedEarly = true);
    unawaited(_syncWordAudio(null));
  }

  void _continueSession() {
    if (_currentAnswer != null) {
      _moveToNextCard();
      return;
    }
    setState(() => _endedEarly = false);
    unawaited(_syncWordAudio(_currentCard?.word));
  }

  Future<void> _syncWordAudio(LearningWord? word) async {
    await _audioController.autoplay(word?.audioAssetPath);
  }

  Future<void> _replayCurrentWordAudio() async {
    final word = (_currentAnswer?.word ?? _currentCard?.word);
    final audioAssetPath = word?.audioAssetPath;
    if (audioAssetPath == null || audioAssetPath.trim().isEmpty) {
      return;
    }
    if (!_audioController.hasAudio) {
      return;
    }

    try {
      await _audioController.toggle(
        audioAssetPath,
        beforePlay: () => showAudioPlaybackHintIfNeeded(
          context: context,
          awareness: widget.audioPlaybackAwareness,
        ),
        recheckBeforePlay: true,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).wordOfDayAudioFailure),
        ),
      );
    }
  }

  void _handleAudioStateChanged() {
    if (!mounted) {
      return;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).appTokens;
    final currentCard = _currentCard;
    if (currentCard == null || _endedEarly) {
      if (_session.wordCount > 0 && _session.answeredCount > 0) {
        final canContinue = currentCard != null && _endedEarly;
        return FlashcardCompletedState(
          mode: _session.deckMode,
          wordCount: _session.answeredCount,
          correctAnswers: _session.correctAnswers,
          repeatAnswers: _session.repeatAnswers,
          reviewWordCount: _session.reviewWordCount,
          repeatWords: _session.repeatWords,
          remainingCount: _currentAnswer == null
              ? _session.remainingCount + 1
              : _session.remainingCount,
          onContinue: canContinue ? _continueSession : null,
          onRestartDeck: _restartDeck,
          onChanged: _changeDeckMode,
        );
      }

      return FlashcardEmptyState(
        mode: _session.deckMode,
        onChanged: _changeDeckMode,
      );
    }

    final word = _currentAnswer?.word ?? currentCard.word;
    final currentContext = _currentAnswer?.context ?? currentCard.context;
    final hasAnswered = _currentAnswer != null;
    final isKnownAnswer = _currentAnswer?.known == true;
    final isLastCard = _session.seenCount == _session.wordCount;
    final wordId = currentCard.word.wordId;

    final topCard = Container(
      key: ValueKey('prompt_$wordId'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.elevatedSurface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlashcardPromptPanel(
            hebrew: word.hebrew,
            transcription: word.transcription,
            audioButton: _audioController.hasAudio
                ? PracticeAudioButton(
                    key: const ValueKey('flashcards_audio_button'),
                    isBusy: _audioController.isBusy,
                    isPlaying: _audioController.isPlaying,
                    onPressed: _audioController.isBusy
                        ? null
                        : _replayCurrentWordAudio,
                  )
                : null,
          ),
          const SizedBox(height: 16),
          FlashcardContextPanel(
            context: currentContext,
            isAnswerRevealed: hasAnswered,
          ),
        ],
      ),
    );

    final Widget actionArea = hasAnswered
        ? FlashcardAnswerRevealCard(
            key: ValueKey('action_${wordId}_a'),
            isKnownAnswer: isKnownAnswer,
            translation: word.translationFor(
              Localizations.localeOf(context).languageCode,
            ),
            onTap: _moveToNextCard,
            isLastCard: isLastCard,
          )
        : FlashcardSwipeHintStrip(
            key: ValueKey('action_${wordId}_q'),
            onRepeatTap: () => _answerCard(false),
            onKnowTap: () => _answerCard(true),
          );

    Widget slideTransitionBuilder(Widget child, Animation<double> animation) {
      final slide = Tween<Offset>(
        begin: Offset(_slideDirection * 0.18, 0),
        end: Offset.zero,
      ).animate(animation);
      return SlideTransition(
        position: slide,
        child: FadeTransition(opacity: animation, child: child),
      );
    }

    return GestureDetector(
      onHorizontalDragEnd: hasAnswered ? null : _handleCardSwipe,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: tokens.pagePadding.copyWith(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: slideTransitionBuilder,
              layoutBuilder:
                  (Widget? currentChild, List<Widget> previousChildren) {
                    return Stack(
                      alignment: Alignment.topCenter,
                      children: <Widget>[...previousChildren, ?currentChild],
                    );
                  },
              child: topCard,
            ),
            const Spacer(),
            FlashcardProgressStrip(
              currentCardNumber: _session.currentCardNumber,
              wordCount: _session.wordCount,
              sessionProgress: _session.sessionProgress,
              onFinish: _session.answeredCount > 0 ? _endSession : null,
            ),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: slideTransitionBuilder,
              layoutBuilder:
                  (Widget? currentChild, List<Widget> previousChildren) {
                    return Stack(
                      alignment: Alignment.bottomCenter,
                      children: <Widget>[...previousChildren, ?currentChild],
                    );
                  },
              child: actionArea,
            ),
          ],
        ),
      ),
    );
  }
}
