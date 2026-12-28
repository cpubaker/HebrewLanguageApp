import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../services/lesson_exercise_results_store.dart';
import '../../../theme/app_theme.dart';
import '../app_section_card.dart';

class GuideExerciseCard extends StatelessWidget {
  const GuideExerciseCard({super.key, required this.onStart, this.bestResult});

  final VoidCallback onStart;
  final LessonExerciseResult? bestResult;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;
    final localizations = AppLocalizations.of(context);
    final best = bestResult;

    return AppSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            localizations.exerciseTitle,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            best == null
                ? localizations.exerciseCardBody
                : localizations.exerciseBest(best.correct, best.total),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.secondaryText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onStart,
            icon: Icon(
              best == null ? Icons.play_arrow_rounded : Icons.replay_rounded,
            ),
            label: Text(
              best == null
                  ? localizations.exerciseStart
                  : localizations.exerciseAgain,
            ),
          ),
        ],
      ),
    );
  }
}
