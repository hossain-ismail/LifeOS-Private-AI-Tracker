import 'package:flutter/widgets.dart';

/// How much room the app has, by width (not by orientation: a phone turned
/// sideways is wide, and a tablet in split-screen is narrow).
enum WindowSize {
  /// Phones held upright: under 600 dp.
  compact,

  /// Large phones sideways, small tablets: 600 to 839 dp.
  medium,

  /// Tablets and the like: 840 dp and more.
  expanded;

  /// From this width on, the app is "wide": side rail, no scaling.
  static const double mediumFrom = 600;
  static const double expandedFrom = 840;

  static WindowSize fromWidth(double width) {
    if (width >= expandedFrom) return expanded;
    if (width >= mediumFrom) return medium;
    return compact;
  }

  bool get isWide => this != compact;
}

extension WindowSizeContext on BuildContext {
  /// The size class of the current window; rebuilds when it changes class.
  WindowSize get windowSize =>
      WindowSize.fromWidth(MediaQuery.sizeOf(this).width);
}
