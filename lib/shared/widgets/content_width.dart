import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Keeps the content of a page about 560 logical pixels wide and centred on a
/// wide screen (a tablet, or a phone turned sideways) instead of stretching
/// edge to edge. On a phone it changes nothing: the page keeps its normal
/// side gutter.
///
/// It is padding, not a wrapper widget, because pages that fill the screen
/// with a `SliverFillRemaining` need their child to keep the full height.
abstract class ContentWidth {
  /// The widest a page's content gets, including its gutters.
  static const double max = 560;

  /// The normal space at each side.
  static const double gutter = 20;

  /// Side padding for the current screen: the gutter, plus whatever extra is
  /// needed to centre a [max]-wide column.
  static double sidePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return gutter + math.max(0, (width - max) / 2);
  }

  /// How much width is left for content inside the padding.
  static double availableWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return math.min(width, max) - gutter * 2;
  }
}
