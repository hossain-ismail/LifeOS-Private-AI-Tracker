import 'package:flutter/material.dart';

import '../translations/strings.dart';
import 'shell_tab.dart';
import '../../core/layout/scale.dart';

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
            Icon(
              tab.selectedIcon,
              size: 40.w,
              color: theme.colorScheme.primary,
            ),
            SizedBox(height: 12.w),
            Text(tab.title.text, style: theme.textTheme.titleLarge),
            SizedBox(height: 4.w),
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
