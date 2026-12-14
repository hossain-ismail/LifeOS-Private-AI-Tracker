import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart' as su;

import 'window_size.dart';

/// Sizes that follow the width of a phone: `16.w` is 16 dp on the design
/// phone (411 dp wide), about 12.5 on a 320 dp phone and 18 on a 460 dp one.
///
/// On wide screens (tablets, phones sideways) nothing scales: `16.w` is 16.
/// A tablet should show more, not the same thing twice as big.
///
/// This is the only file that knows about `flutter_screenutil`. If that
/// package ever stops working, only this file changes.
extension LayoutScale on num {
  /// A length (space, size, radius) scaled to the phone's width.
  double get w => _ready ? su.ScreenUtil().setWidth(this) : toDouble();

  /// A font size scaled to the phone's width. The user's own text-size
  /// setting still applies on top of it.
  double get sp => _ready ? su.ScreenUtil().setSp(this) : toDouble();
}

/// The smallest size, in logical pixels, of anything a finger has to hit.
const double minTapSize = 48;

/// A size for something tappable. It follows the phone's width like `.w` but
/// never goes below [minTapSize]: on a small phone `48.w` alone would shrink
/// to 37 and become hard to hit.
double tapSize([num size = 48]) => math.max(minTapSize, LayoutScale(size).w);

bool _ready = false;

/// The width the app was designed for.
const double designWidth = 411;

/// Tells the scaling the screen size. Put it once, above every page
/// (`MaterialApp.builder`); it re-reads the size when the phone rotates or
/// the window changes.
class AdaptiveScale extends StatefulWidget {
  const AdaptiveScale({super.key, required this.child});

  final Widget child;

  @override
  State<AdaptiveScale> createState() => _AdaptiveScaleState();
}

class _AdaptiveScaleState extends State<AdaptiveScale> {
  double? _lastScale;

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final width = data.size.width;
    final wide = WindowSize.fromWidth(width).isWide;
    // On a wide screen the design size is the screen itself: a scale of 1.
    final design = wide ? data.size : Size(designWidth, data.size.height);
    su.ScreenUtil.init(context, designSize: design);
    _ready = true;

    final scale = wide ? 1.0 : width / designWidth;
    if (_lastScale != null && _lastScale != scale) _rebuildBelow(context);
    _lastScale = scale;
    return widget.child;
  }

  /// Pages made of unchanged widgets would keep their old sizes when the
  /// scale changes, so ask everything below to build again.
  void _rebuildBelow(BuildContext context) {
    void mark(Element element) {
      element.markNeedsBuild();
      element.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  void dispose() {
    _ready = false;
    super.dispose();
  }
}
