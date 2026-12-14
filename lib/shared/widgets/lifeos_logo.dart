import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/translations/strings.dart';

/// The LifeOS logo. Use this everywhere the logo is shown, so size, loading
/// and the screen-reader label stay the same on every screen.
class LifeOsLogo extends StatelessWidget {
  const LifeOsLogo({super.key, this.size = 120, this.decorative = false});

  static const String assetPath = 'assets/images/logo.png';

  /// The source image is 1024 px. Showing it larger than that would blur it.
  static const double maxSize = 1024;

  /// Width and height in logical pixels.
  final double size;

  /// Set to true when the logo is only decoration next to text that already
  /// says "LifeOS", so a screen reader does not read it twice.
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    assert(
      size <= maxSize,
      'The logo is a 1024 px image; $size would blur it.',
    );
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    // Decode at the size it is shown, not at 1024 px, to save memory.
    final decodeWidth = math.min(maxSize, size * pixelRatio).round();
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      cacheWidth: decodeWidth,
      semanticLabel: decorative ? null : Strings.logoLabel.text,
      excludeFromSemantics: decorative,
    );
  }
}
