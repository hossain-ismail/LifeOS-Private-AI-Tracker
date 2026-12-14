import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../translations/strings.dart';

/// The round AI button that sits on the top edge of the bottom bar.
class AiFab extends StatelessWidget {
  const AiFab({super.key, required this.onPressed});

  /// Gradient circle, without the ring around it.
  static const double diameter = 54;

  /// Ring around the circle. It separates the button from the bar.
  static const double ringWidth = 4;

  static const double size = diameter + ringWidth * 2;

  /// How far the gradient circle rises above the bar's top line.
  static const double riseAboveBar = 13;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // Same colour as the page behind the bar (the design's 4px ring), so the
    // button looks cut out of the bar.
    final ringColor = Theme.of(context).scaffoldBackgroundColor;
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
          padding: const EdgeInsets.all(ringWidth),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ringColor,
            boxShadow: [
              BoxShadow(
                color: AppColors.violet.withValues(alpha: 0.38),
                blurRadius: 24,
                offset: const Offset(0, 12),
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
            child: const Icon(Icons.auto_awesome, color: Colors.white),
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
