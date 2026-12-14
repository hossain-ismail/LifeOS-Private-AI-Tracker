import 'package:flutter/material.dart';

import 'shell_tab.dart';

/// Home · Money · (gap for the AI button) · Time · Health.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.current,
    required this.onSelected,
  });

  final ShellTab current;
  final ValueChanged<ShellTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outline)),
        ),
        child: SafeArea(
          top: false,
          // At least 70 high, taller when the user's text is large, so the
          // labels are never squeezed out.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 70),
            child: Row(
              children: [
                _item(context, ShellTab.home),
                _item(context, ShellTab.money),
                // Space for the AI button, which floats above (see ShellPage).
                const Expanded(child: SizedBox.shrink()),
                _item(context, ShellTab.time),
                _item(context, ShellTab.health),
              ],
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
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: tab.title.text,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onSelected(tab),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? tab.selectedIcon : tab.icon, color: color),
                const SizedBox(height: 2),
                // Labels grow with the user's text size only up to 1.3 times,
                // like Material's own navigation bar, so four of them still
                // fit in a row on a narrow phone.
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
