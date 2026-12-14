import 'package:flutter/material.dart';

import 'ai_fab.dart';
import 'shell_tab.dart';

/// The navigation for wide screens (tablets, phones turned sideways): a
/// column at the left edge with the AI button on top and the tabs below.
/// It scrolls, so a short landscape screen or large text never hides a tab.
class AppSideRail extends StatelessWidget {
  const AppSideRail({
    super.key,
    required this.tabs,
    required this.current,
    required this.onSelected,
    required this.onAiPressed,
  });

  /// How wide the rail is.
  static const double width = 96;

  final List<ShellTab> tabs;
  final ShellTab current;
  final ValueChanged<ShellTab> onSelected;
  final VoidCallback onAiPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: scheme.outline)),
        ),
        child: SizedBox(
          width: width,
          child: SafeArea(
            right: false,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  AiFab(onPressed: onAiPressed, ringColor: scheme.surface),
                  const SizedBox(height: 16),
                  for (final tab in tabs) _item(context, tab),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, ShellTab tab) {
    final scheme = Theme.of(context).colorScheme;
    final selected = tab == current;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.title.text,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onSelected(tab),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72, minWidth: width),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? tab.selectedIcon : tab.icon, color: color),
                const SizedBox(height: 2),
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    tab.title.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
