import 'package:flutter/material.dart';

import '../../core/layout/scale.dart';
import '../theme/app_colors.dart';
import '../translations/strings.dart';

/// The round AI button that sits on the top edge of the bottom bar.
class AiFab extends StatelessWidget {
  const AiFab({super.key, required this.onPressed, this.ringColor});

  /// The ring's colour; by default the page behind (the button then looks
  /// cut out of the bar below it). On the side rail it is the rail's colour.
  final Color? ringColor;

  /// Gradient circle, without the ring around it.
  static double get diameter => 54.w;

  /// Ring around the circle. It separates the button from the bar.
  static double get ringWidth => 4.w;

  static double get size => diameter + ringWidth * 2;

  /// How far the gradient circle rises above the bar's top line.
  static double get riseAboveBar => 13.w;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // Same colour as the page behind the bar (the design's 4px ring), so the
    // button looks cut out of the bar.
    final ring = ringColor ?? Theme.of(context).scaffoldBackgroundColor;
    return Semantics(
      button: true,
      label: Strings.aiAssistant.text,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        // The glow is on the whole outer circle (ring included), as in the
        // design, so the ring itself stays clean instead of turning violet.
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(ringWidth),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ring,
            boxShadow: [
              BoxShadow(
                color: AppColors.violet.withValues(alpha: 0.38),
                blurRadius: 24.w,
                offset: Offset(0, 12.w),
              ),
            ],
          ),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.violet, AppColors.primary],
              ),
            ),
            child: Icon(Icons.auto_awesome, size: 24.w, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Puts [AiFab] in the middle of the screen, rising above the bottom bar.
class AiFabLocation extends FloatingActionButtonLocation {
  const AiFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final x =
        (geometry.scaffoldSize.width -
            geometry.floatingActionButtonSize.width) /
        2;
    // contentBottom is the top of the bottom bar.
    final y = geometry.contentBottom - AiFab.riseAboveBar - AiFab.ringWidth;
    return Offset(x, y);
  }
}
