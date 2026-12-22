import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../theme/app_theme.dart';

class FlashcardProgressStrip extends StatelessWidget {
  const FlashcardProgressStrip({
    super.key,
    required this.currentCardNumber,
    required this.wordCount,
    required this.sessionProgress,
    this.onFinish,
  });

  final int currentCardNumber;
  final int wordCount;
  final double sessionProgress;

  /// Ends the session early and opens the summary. Hidden while null.
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;

    final onFinish = this.onFinish;

    return Row(
      children: [
        if (onFinish != null) ...[
          TextButton.icon(
            key: const ValueKey('flashcards-finish'),
            onPressed: onFinish,
            style: TextButton.styleFrom(
              foregroundColor: tokens.secondaryText,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.flag_outlined, size: 18),
            label: Text(AppLocalizations.of(context).flashcardsFinish),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 5,
              value: sessionProgress.clamp(0.0, 1.0),
              backgroundColor: tokens.progressTrack,
              valueColor: AlwaysStoppedAnimation<Color>(tokens.primaryAccent),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$currentCardNumber/$wordCount',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: tokens.secondaryText,
          ),
        ),
      ],
    );
  }
}
