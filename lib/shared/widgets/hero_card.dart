import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/layout/scale.dart';

/// The big green card at the top of a screen (the design's ".hero"): a
/// diagonal green gradient, rounded 26, with a soft green shadow. Text on it
/// is white.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.child,
    this.colors = const [AppColors.primary, Color(0xFF145C34)],
    this.padding,
  });

  final Widget child;

  /// Gradient start and end. Green for money; indigo for time.
  final List<Color> colors;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(22.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(26.w),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.28),
            blurRadius: 34.w,
            offset: Offset(0, 18.w),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: child,
      ),
    );
  }
}

/// A thin rounded progress bar (the design's ".prog"): 7 high, with a track.
class ThinBar extends StatelessWidget {
  const ThinBar({
    super.key,
    required this.fraction,
    required this.color,
    this.onHero = false,
  });

  /// 0 to 1.
  final double fraction;
  final Color color;

  /// On the green card the track is a faint white.
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final track = onHero
        ? Colors.white.withValues(alpha: 0.22)
        : scheme.onSurface.withValues(alpha: 0.09);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: 7.w,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: track)),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fraction.clamp(0.0, 1.0),
                // Without this the fill has no height and cannot be seen.
                heightFactor: 1,
                child: ColoredBox(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small square tile (the design's ".mini"): a coloured upper-case label
/// with an icon, a bold value, a grey line and an optional bar.
class MiniTile extends StatelessWidget {
  const MiniTile({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.caption,
    this.fraction,
    this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String? caption;

  /// When set, a bar is drawn under the text.
  final double? fraction;
  final VoidCallback? onTap;

  /// The value is an invitation, not a number: shown softer.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      label: '$label: $value${caption == null ? '' : '. $caption'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.w),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tapSize()),
          child: Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border.all(color: scheme.outline),
              borderRadius: BorderRadius.circular(20.w),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 15.w, color: color),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.w),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: muted ? 14.sp : 17.sp,
                    fontWeight: muted ? FontWeight.w600 : FontWeight.w800,
                    color: muted ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
                if (caption != null)
                  Padding(
                    padding: EdgeInsets.only(top: 3.w),
                    child: Text(
                      caption!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (fraction != null) ...[
                  SizedBox(height: 9.w),
                  ThinBar(fraction: fraction!, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
