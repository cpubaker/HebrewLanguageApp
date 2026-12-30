import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/learning_bundle.dart';
import '../models/lesson_exercise.dart';
import '../services/lesson_document_loader.dart';
import '../services/lesson_exercise_results_store.dart';
import '../services/verb_form_exercises.dart';
import '../services/verb_forms.dart';
import '../theme/app_theme.dart';
import 'lesson_exercise_screen.dart';
import 'workspace_screen.dart';

/// Lets the learner pick a tense and then choose the right verb forms.
class VerbFormsScreen extends StatefulWidget {
  const VerbFormsScreen({
    super.key,
    required this.lessons,
    required this.documentLoader,
    this.resultsStore = const SharedPreferencesLessonExerciseResultsStore(),
    this.random,
  });

  final List<LessonEntry> lessons;
  final LessonDocumentLoader documentLoader;
  final LessonExerciseResultsStore resultsStore;
  final Random? random;

  @override
  State<VerbFormsScreen> createState() => _VerbFormsScreenState();
}

class _VerbFormsScreenState extends State<VerbFormsScreen> {
  late final Random _random = widget.random ?? Random();
  final Map<VerbTense, LessonExerciseResult> _bestResults =
      <VerbTense, LessonExerciseResult>{};
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadBestResults());
  }

  static String _resultKey(VerbTense tense) => 'verb_forms_${tense.name}';

  Future<void> _loadBestResults() async {
    for (final tense in VerbTense.values) {
      final result = await widget.resultsStore.load(_resultKey(tense));
      if (!mounted) {
        return;
      }
      // A round finished in the meantime is newer than what was stored.
      if (result != null && !_bestResults.containsKey(tense)) {
        setState(() => _bestResults[tense] = result);
      }
    }
  }

  Future<void> _saveResult(VerbTense tense, LessonExerciseResult result) async {
    final best = await widget.resultsStore.saveIfBest(
      _resultKey(tense),
      result,
    );
    if (mounted) {
      setState(() => _bestResults[tense] = best);
    }
  }

  Future<void> _open(VerbTense tense, String title) async {
    if (_isOpening) {
      return;
    }
    _isOpening = true;

    final localizations = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    try {
      final List<VerbForms> verbs;
      try {
        verbs = await Future.wait(
          practiceVerbLessons(widget.lessons, tense).map(
            (lesson) async => VerbForms.fromLesson(
              verbLessonId(lesson),
              await widget.documentLoader.load(lesson.assetPath),
            ),
          ),
        );
      } on Object catch (error) {
        debugPrint('Failed to load verb forms: $error');
        _showLoadFailure(localizations);
        return;
      }
      if (!mounted) {
        return;
      }
      if (verbs.isEmpty) {
        _showLoadFailure(localizations);
        return;
      }

      List<LessonExercise> newTasks() => buildVerbFormExercises(
        verbs: verbs,
        tense: tense,
        languageCode: languageCode,
        random: _random,
      );

      final tasks = newTasks();
      await Navigator.of(context).push(
        MaterialPageRoute<LessonExerciseExit>(
          builder: (_) => LessonExerciseScreen(
            tasks: tasks,
            tasksForRestart: newTasks,
            title: title,
            doneBody: localizations.verbFormsDoneBody,
            backLabel: localizations.verbFormsBack,
            random: _random,
            onFinished: (result) => _saveResult(tense, result),
          ),
        ),
      );
    } finally {
      _isOpening = false;
    }
  }

  void _showLoadFailure(AppLocalizations localizations) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(localizations.verbFormsLoadFailure)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final tokens = Theme.of(context).appTokens;

    WorkspaceShortcut shortcut(
      VerbTense tense,
      String title,
      String body,
      IconData icon,
    ) {
      final best = _bestResults[tense];
      return WorkspaceShortcut(
        title: title,
        subtitle: best == null
            ? body
            : '$body\n${localizations.exerciseBest(best.correct, best.total)}',
        icon: icon,
        accent: tokens.verbAccent,
        onTap: () => unawaited(_open(tense, title)),
      );
    }

    return WorkspaceHubScreen(
      title: localizations.workspaceVerbFormsTitle,
      subtitle: localizations.verbFormsSubtitle,
      shortcuts: [
        shortcut(
          VerbTense.present,
          localizations.verbFormsPresent,
          localizations.verbFormsPresentBody,
          Icons.today_rounded,
        ),
        shortcut(
          VerbTense.past,
          localizations.verbFormsPast,
          localizations.verbFormsPastBody,
          Icons.history_rounded,
        ),
        shortcut(
          VerbTense.future,
          localizations.verbFormsFuture,
          localizations.verbFormsFutureBody,
          Icons.update_rounded,
        ),
      ],
    );
  }
}
