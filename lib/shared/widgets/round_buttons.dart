import 'package:flutter/material.dart';

import '../../core/layout/scale.dart';

/// A round icon button with a 48 px tap area.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24.w,
        child: SizedBox(
          width: tapSize(),
          height: tapSize(),
          child: Center(
            child: Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: scheme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outline),
              ),
              child: Icon(
                icon,
                size: 20.w,
                color: enabled
                    ? scheme.onSurface
                    : scheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AddFab extends StatelessWidget {
  const AddFab({
    super.key,
    required this.onTap,
    required this.label,
    this.color,
  });

  final VoidCallback onTap;
  final String label;

  /// The module's colour (amber for Money, indigo for Time). Defaults to the
  /// primary green.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = color ?? scheme.primary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(19.w),
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19.w),
          boxShadow: [
            BoxShadow(
              color: fill.withValues(alpha: 0.42),
              blurRadius: 30.w,
              offset: Offset(0, 16.w),
            ),
          ],
        ),
        child: Material(
          color: fill,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: SizedBox(
              width: tapSize(56),
              height: tapSize(56),
              child: Icon(Icons.add, size: 26.w, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
