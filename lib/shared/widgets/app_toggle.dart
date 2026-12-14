import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The on/off switch from the design (47 x 28, white round thumb).
///
/// It only draws the state. Wrap it in something tappable that has a
/// semantics label (for example a whole list row), because this widget is not
/// a button by itself.
class AppToggle extends StatelessWidget {
  const AppToggle({super.key, required this.value});

  final bool value;

  static const double width = 47;
  static const double height = 28;
  static const double thumbSize = 22;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value
              ? theme.colorScheme.primary
              : AppColors.toggleOff(theme.brightness),
          borderRadius: BorderRadius.circular(99),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            key: const ValueKey('toggle-thumb'),
            width: thumbSize,
            height: thumbSize,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x2E000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
