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
          child: SizedBox(
            height: 70,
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? tab.selectedIcon : tab.icon, color: color),
              const SizedBox(height: 2),
              Text(
                tab.title.text,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
