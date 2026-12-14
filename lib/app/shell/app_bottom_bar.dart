import 'package:flutter/material.dart';

import 'shell_tab.dart';
import '../../core/layout/scale.dart';

/// The tabs, with a gap in the middle for the AI button: Home · Money · (AI) ·
/// Time · Health when everything is on, fewer tabs when modules are off. The
/// tabs are split around the AI button: 2 tabs 1+1, 3 tabs 2+1, 4 tabs 2+2.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.tabs,
    required this.current,
    required this.onSelected,
  });

  final List<ShellTab> tabs;
  final ShellTab current;
  final ValueChanged<ShellTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final leftCount = (tabs.length + 1) ~/ 2;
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
            constraints: BoxConstraints(minHeight: 70.w),
            child: Row(
              children: [
                for (final tab in tabs.take(leftCount)) _item(context, tab),
                // Space for the AI button, which floats above (see ShellPage).
                const Expanded(child: SizedBox.shrink()),
                for (final tab in tabs.skip(leftCount)) _item(context, tab),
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
            padding: EdgeInsets.symmetric(vertical: 8.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? tab.selectedIcon : tab.icon, color: color),
                SizedBox(height: 2.w),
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
                      fontSize: 11.sp,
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
