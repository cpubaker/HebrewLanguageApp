import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'widgets/app_page_header.dart';
import 'widgets/app_section_card.dart';

class WorkspaceShortcut {
  const WorkspaceShortcut({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
}

class WorkspaceHubScreen extends StatelessWidget {
  const WorkspaceHubScreen({
    super.key,
    this.title,
    required this.subtitle,
    required this.shortcuts,
  });

  final String? title;
  final String subtitle;
  final List<WorkspaceShortcut> shortcuts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.appTokens;
    final resolvedTitle = title;

    return ListView(
      padding: tokens.pagePadding.copyWith(bottom: 32),
      children: [
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (resolvedTitle != null)
                AppPageHeader(title: resolvedTitle, subtitle: subtitle)
              else
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.mutedText,
                    height: 1.45,
                  ),
                ),
              if (shortcuts.isNotEmpty) ...[
                const SizedBox(height: 18),
                Column(
                  children: [
                    for (var index = 0; index < shortcuts.length; index += 1)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: index == shortcuts.length - 1 ? 0 : 12,
                        ),
                        child: _WorkspaceShortcutTile(
                          shortcut: shortcuts[index],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _WorkspaceShortcutTile extends StatelessWidget {
  const _WorkspaceShortcutTile({required this.shortcut});

  final WorkspaceShortcut shortcut;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).appTokens;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: shortcut.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tokens.accentSubtleSurface(shortcut.accent),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.accentMediumSurface(shortcut.accent),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(shortcut.icon, color: shortcut.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shortcut.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      shortcut.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: tokens.mutedText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
