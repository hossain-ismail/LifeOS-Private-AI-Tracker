import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'chart_geometry.dart';

/// A donut: one coloured arc per value. It only draws. The words (names,
/// shares, amounts) are written next to it as text, and [semanticLabel] says
/// the whole picture to a screen reader.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.values,
    required this.colors,
    required this.size,
    required this.strokeWidth,
    required this.track,
    required this.semanticLabel,
    this.child,
  });

  final List<int> values;
  final List<Color> colors;
  final double size;
  final double strokeWidth;

  /// The pale ring behind the arcs.
  final Color track;
  final String semanticLabel;

  /// Shown in the hole (the total).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: CustomPaint(
                size: Size.square(size),
                painter: _DonutPainter(values, colors, strokeWidth, track),
              ),
            ),
            // The total in the middle is already in [semanticLabel], so a
            // screen reader must not read it a second time.
            if (child != null)
              ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.all(strokeWidth + 8),
                  child: child,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.strokeWidth, this.track);

  final List<int> values;
  final List<Color> colors;
  final double strokeWidth;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - strokeWidth) / 2,
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = track;
    canvas.drawArc(rect, 0, 2 * math.pi, false, ring);

    final arcs = ChartGeometry.donut(values);
    // The values that are drawn keep their colour even when a zero between
    // them is skipped.
    final shownColors = [
      for (var i = 0; i < values.length; i++)
        if (values[i] > 0) colors[i % colors.length],
    ];
    // A thin gap between neighbours (not for a single full circle).
    final gap = arcs.length > 1 ? 0.03 : 0.0;
    for (var i = 0; i < arcs.length; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = shownColors[i];
      canvas.drawArc(
        rect,
        arcs[i].start + gap / 2,
        math.max(0.0, arcs[i].sweep - gap),
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.values != values ||
      old.colors != colors ||
      old.strokeWidth != strokeWidth ||
      old.track != track;
}
