import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/lesson_exercise.dart';
import '../services/lesson_exercise_results_store.dart';
import '../services/lesson_exercise_session.dart';
import '../services/lesson_text_direction.dart';
import '../theme/app_theme.dart';
import 'widgets/practice_completion_card.dart';
import 'widgets/practice_feedback_card.dart';

/// Tells the lesson screen what to do after the exercises are closed.
enum LessonExerciseExit { nextLesson }

class LessonExerciseScreen extends StatefulWidget {
  const LessonExerciseScreen({
    super.key,
    required this.tasks,
    required this.onFinished,
    this.hasNextLesson = false,
    this.random,
    this.title,
    this.doneBody,
    this.backLabel,
    this.tasksForRestart,
  });

  final List<LessonExercise> tasks;
  final FutureOr<void> Function(LessonExerciseResult result) onFinished;
  final bool hasNextLesson;
  final Random? random;

  /// Texts for exercises that do not belong to a guide lesson.
  final String? title;
  final String? doneBody;
  final String? backLabel;

  /// Makes new tasks for another round. Without it the same ones repeat.
  final List<LessonExercise> Function()? tasksForRestart;

  @override
  State<LessonExerciseScreen> createState() => _LessonExerciseScreenState();
}

class _LessonExerciseScreenState extends State<LessonExerciseScreen> {
  final GlobalKey _feedbackKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  late final Random _random = widget.random ?? Random();

  late LessonExerciseSession _session;
  List<ExerciseOption> _options = const <ExerciseOption>[];
  List<HebrewPhrase> _tiles = const <HebrewPhrase>[];
  final List<int> _placedTiles = <int>[];
  ExerciseOption? _selectedOption;
  bool _lastAnswerCorrect = false;
  bool _showPronunciation = true;

  String get _languageCode => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    _startSession(widget.tasks);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _startSession(List<LessonExercise> tasks) {
    _session = LessonExerciseSession(tasks);
    _prepareTask();
  }

  void _prepareTask() {
    _selectedOption = null;
    _placedTiles.clear();
    if (_session.isFinished) {
      return;
    }

    final task = _session.current;
    _options = List<ExerciseOption>.of(task.options)..shuffle(_random);
    _tiles = List<HebrewPhrase>.of(task.tiles)..shuffle(_random);
    // A shuffled row that already reads as the answer gives it away.
    if (task.type == LessonExerciseType.build &&
        task.acceptsWords(
          _tiles
              .map((tile) => tile.text)
              .take(task.result.text.split(' ').length),
        )) {
      _tiles = _tiles.reversed.toList(growable: false);
    }
  }

  void _submit({required bool isCorrect}) {
    if (_session.isAnswered) {
      return;
    }

    setState(() {
      _lastAnswerCorrect = isCorrect;
      _session.submit(isCorrect: isCorrect);
    });
    // On a small phone the explanation can end up below the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final feedbackContext = _feedbackKey.currentContext;
      if (feedbackContext != null && feedbackContext.mounted) {
        unawaited(
          Scrollable.ensureVisible(
            feedbackContext,
            alignment: 1,
            duration: const Duration(milliseconds: 220),
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ),
        );
      }
    });
  }

  void _selectOption(ExerciseOption option) {
    if (_session.isAnswered) {
      return;
    }
    _selectedOption = option;
    _submit(isCorrect: option.isCorrect);
  }

  void _toggleTile(int index) {
    if (_session.isAnswered) {
      return;
    }
    setState(() {
      if (!_placedTiles.remove(index)) {
        _placedTiles.add(index);
      }
    });
  }

  void _next() {
    setState(() {
      _session.next();
      _prepareTask();
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    if (_session.isFinished) {
      unawaited(
        Future<void>.value(
          widget.onFinished(
            LessonExerciseResult(
              correct: _session.firstTryCorrect,
              total: _session.total,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? localizations.exerciseTitle),
        actions: [
          if (!_session.isFinished)
            IconButton(
              tooltip: _showPronunciation
                  ? localizations.exerciseHidePronunciation
                  : localizations.exerciseShowPronunciation,
              isSelected: _showPronunciation,
              icon: const Icon(Icons.subtitles_off_outlined),
              selectedIcon: const Icon(Icons.subtitles_outlined),
              onPressed: () {
                setState(() {
                  _showPronunciation = !_showPronunciation;
                });
              },
            ),
        ],
      ),
      body: SafeArea(
        child: _session.isFinished
            ? _buildSummary(localizations)
            : _buildTask(localizations),
      ),
    );
  }

  Widget _buildSummary(AppLocalizations localizations) {
    final correct = _session.firstTryCorrect;
    final total = _session.total;
    final isPerfect = correct == total;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        PracticeCompletionCard(
          badgeLabel: localizations.exerciseDoneBadge,
          title: isPerfect
              ? localizations.exerciseDonePerfect
              : localizations.exerciseDoneTitle(correct, total),
          body: isPerfect
              ? null
              : widget.doneBody ?? localizations.exerciseDoneBody,
          stats: const <PracticeCompletionStat>[],
          primaryAction: widget.hasNextLesson
              ? PracticeCompletionAction(
                  label: localizations.guideNextTopic,
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () {
                    Navigator.of(context).pop(LessonExerciseExit.nextLesson);
                  },
                )
              : PracticeCompletionAction(
                  label: widget.backLabel ?? localizations.exerciseBackToLesson,
                  icon: Icons.menu_book_rounded,
                  onPressed: () => Navigator.of(context).pop(),
                ),
          secondaryAction: PracticeCompletionAction(
            label: localizations.exerciseAgain,
            icon: Icons.replay_rounded,
            style: PracticeCompletionActionStyle.outlined,
            onPressed: () => setState(() {
              _startSession(widget.tasksForRestart?.call() ?? _session.tasks);
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildTask(AppLocalizations localizations) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;
    final task = _session.current;
    final phrase = task.phrase;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _session.position / _session.queueLength,
                    minHeight: 6,
                    color: tokens.guideAccent,
                    backgroundColor: tokens.progressTrack,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _session.isRetry
                      ? localizations.exerciseRetryStep
                      : localizations.exerciseStep(
                          _session.position + 1,
                          _session.total,
                        ),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.mutedText,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  task.prompt.forLanguage(_languageCode),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                if (phrase != null) ...[
                  const SizedBox(height: 18),
                  _HebrewWithPronunciation(
                    phrase: phrase,
                    languageCode: _languageCode,
                    showPronunciation: _showPronunciation,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (task.type == LessonExerciseType.choose)
                  for (final option in _options) ...[
                    _OptionButton(
                      option: option,
                      languageCode: _languageCode,
                      showPronunciation: _showPronunciation,
                      isAnswered: _session.isAnswered,
                      isSelected: identical(option, _selectedOption),
                      onTap: () => _selectOption(option),
                    ),
                    const SizedBox(height: 10),
                  ]
                else
                  ..._buildTiles(localizations, task),
                if (_session.isAnswered) ...[
                  const SizedBox(height: 8),
                  KeyedSubtree(
                    key: _feedbackKey,
                    child: _buildFeedback(localizations, task),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_session.isAnswered || task.type == LessonExerciseType.build)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: _buildBottomActions(localizations, task),
          ),
      ],
    );
  }

  Widget _buildBottomActions(
    AppLocalizations localizations,
    LessonExercise task,
  ) {
    if (_session.isAnswered) {
      return FilledButton(
        onPressed: _next,
        child: Text(localizations.writingNext),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: _placedTiles.isEmpty
              ? null
              : () => _submit(
                  isCorrect: task.acceptsWords(
                    _placedTiles.map((index) => _tiles[index].text),
                  ),
                ),
          child: Text(localizations.writingCheck),
        ),
        TextButton(
          onPressed: () => _submit(isCorrect: false),
          child: Text(localizations.exerciseShowAnswer),
        ),
      ],
    );
  }

  List<Widget> _buildTiles(
    AppLocalizations localizations,
    LessonExercise task,
  ) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;

    Widget tile(int index) => _WordTile(
      key: ValueKey<String>('exercise_tile_$index'),
      phrase: _tiles[index],
      languageCode: _languageCode,
      showPronunciation: _showPronunciation,
      onTap: _session.isAnswered ? null : () => _toggleTile(index),
    );

    return [
      Text(
        localizations.exerciseBuildHint,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: tokens.secondaryText,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 14),
      Container(
        key: const ValueKey<String>('exercise_answer_row'),
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.subtleSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: tokens.outlineSoft),
        ),
        child: _RtlWrap(
          children: [for (final index in _placedTiles) tile(index)],
        ),
      ),
      if (!_session.isAnswered) ...[
        const SizedBox(height: 18),
        _RtlWrap(
          children: [
            for (var index = 0; index < _tiles.length; index += 1)
              if (!_placedTiles.contains(index)) tile(index),
          ],
        ),
      ],
      const SizedBox(height: 10),
    ];
  }

  Widget _buildFeedback(AppLocalizations localizations, LessonExercise task) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;

    return PracticeFeedbackCard(
      tone: _lastAnswerCorrect
          ? PracticeFeedbackTone.success
          : PracticeFeedbackTone.error,
      title: _lastAnswerCorrect
          ? localizations.writingCorrect
          : localizations.writingCorrectAnswer,
      primaryText: task.result.text,
      primaryTextDirection: TextDirection.rtl,
      extraContent: Text(
        '${task.result.pronunciation.forLanguage(_languageCode)}\n'
        '${task.meaning.forLanguage(_languageCode)}',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: tokens.secondaryText,
          height: 1.45,
        ),
      ),
      message: prepareBidirectionalLessonText(
        task.why.forLanguage(_languageCode),
      ),
    );
  }
}

class _RtlWrap extends StatelessWidget {
  const _RtlWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Wrap(spacing: 10, runSpacing: 10, children: children),
    );
  }
}

class _HebrewWithPronunciation extends StatelessWidget {
  const _HebrewWithPronunciation({
    required this.phrase,
    required this.languageCode,
    required this.showPronunciation,
    this.style,
  });

  final HebrewPhrase phrase;
  final String languageCode;
  final bool showPronunciation;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          phrase.text,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          style: style,
        ),
        if (showPronunciation) ...[
          const SizedBox(height: 2),
          Text(
            phrase.pronunciation.forLanguage(languageCode),
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.appTokens.secondaryText,
            ),
          ),
        ],
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.languageCode,
    required this.showPronunciation,
    required this.isAnswered,
    required this.isSelected,
    required this.onTap,
  });

  final ExerciseOption option;
  final String languageCode;
  final bool showPronunciation;
  final bool isAnswered;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;
    final showCorrect = isAnswered && option.isCorrect;
    final showWrong = isAnswered && isSelected && !option.isCorrect;
    final accent = showCorrect
        ? tokens.successAccent
        : showWrong
        ? tokens.dangerAccent
        : null;
    final background = showCorrect
        ? tokens.successSurface
        : showWrong
        ? tokens.dangerSurface
        : tokens.elevatedSurface;
    final phrase = option.phrase;

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: accent ?? tokens.outlineSoft,
          width: accent == null ? 1 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isAnswered ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              // Keeps the text centred when the icon appears on the right.
              const SizedBox(width: 24),
              Expanded(
                child: phrase == null
                    ? Text(
                        option.label!.forLanguage(languageCode),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : _HebrewWithPronunciation(
                        phrase: phrase,
                        languageCode: languageCode,
                        showPronunciation: showPronunciation,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              SizedBox(
                width: 24,
                child: accent == null
                    ? null
                    : Icon(
                        showCorrect
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: accent,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({
    super.key,
    required this.phrase,
    required this.languageCode,
    required this.showPronunciation,
    required this.onTap,
  });

  final HebrewPhrase phrase;
  final String languageCode;
  final bool showPronunciation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;

    return Material(
      color: tokens.elevatedSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.outlineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: _HebrewWithPronunciation(
            phrase: phrase,
            languageCode: languageCode,
            showPronunciation: showPronunciation,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
