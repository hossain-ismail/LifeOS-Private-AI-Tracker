import 'package:flutter/material.dart';

import '../../core/layout/scale.dart';

/// A row of two to four choices where exactly one is picked (All / Expenses /
/// Income / Transfers). Each choice is at least 44 high and shares the width.
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14.w),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) SizedBox(width: 4.w),
            Expanded(
              child: Semantics(
                button: true,
                selected: options[i].$1 == selected,
                label: options[i].$2,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12.w),
                  onTap: () => onChanged(options[i].$1),
                  child: Container(
                    constraints: BoxConstraints(minHeight: tapSize()),
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: options[i].$1 == selected
                          ? scheme.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12.w),
                      border: options[i].$1 == selected
                          ? Border.all(color: scheme.outline)
                          : null,
                    ),
                    child: Text(
                      options[i].$2,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w700,
                        color: options[i].$1 == selected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
