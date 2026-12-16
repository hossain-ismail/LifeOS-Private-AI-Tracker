import 'package:flutter/material.dart';

import '../../core/layout/scale.dart';

/// The white rounded box the design puts around lists and groups.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// A coloured edge, to mark the card that is selected or in use.
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(
          color: borderColor ?? scheme.outline,
          width: borderWidth,
        ),
        borderRadius: BorderRadius.circular(borderColor == null ? 18.w : 20.w),
      ),
      child: child,
    );
  }
}

/// A round icon on a faint tint of its own colour, as the design draws it.
class ToneIcon extends StatelessWidget {
  const ToneIcon({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14.w),
        ),
        child: Icon(icon, size: 20.w, color: color),
      ),
    );
  }
}

/// One line of a list: an icon, a title with a small line under it, and
/// something on the right. At least 56 px high, so it is easy to tap.
class RowTile extends StatelessWidget {
  const RowTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.dimmed = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Draws the line faint (for archived things).
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.w),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 40.w),
        child: Row(
          children: [
            ToneIcon(icon: icon, color: color),
            SizedBox(width: 12.w),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            // The right side (an amount) shrinks instead of overflowing when
            // the text is large or the phone is narrow.
            if (trailing != null) ...[
              SizedBox(width: 8.w),
              Flexible(
                flex: 2,
                fit: FlexFit.tight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: trailing,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: tapSize()),
                child: content,
              ),
            ),
    );
  }
}

/// The small grey heading above a group of cards (the design's ".lbl").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: 4.w, top: 4.w, bottom: 8.w),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
