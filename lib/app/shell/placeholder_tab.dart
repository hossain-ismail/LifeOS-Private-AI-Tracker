import 'package:flutter/material.dart';

import '../translations/strings.dart';
import 'shell_tab.dart';

/// Empty page for a tab whose feature is not built yet. Each feature replaces
/// its placeholder in `ShellPage`.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.tab});

  final ShellTab tab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tab.selectedIcon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(tab.title.text, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              Strings.comingSoon.text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
