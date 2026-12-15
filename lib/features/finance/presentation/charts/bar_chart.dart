import 'package:flutter/material.dart';

import 'chart_geometry.dart';

/// Bars for a few months. It only draws the bars; the month names and the
/// amounts are written as text by the caller, and [semanticLabel] says the
/// whole picture to a screen reader.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.values,
    required this.height,
    required this.color,
    required this.negativeColor,
    required this.track,
    required this.highlight,
    required this.semanticLabel,
  });

  final List<int> values;
  final double height;
  final Color color;
  final Color negativeColor;
  final Color track;

  /// The bar to draw at full strength (the month being looked at); the others
  /// are paler.
  final int highlight;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarPainter(
              values,
              color,
              negativeColor,
              track,
              highlight,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(
    this.values,
    this.color,
    this.negativeColor,
    this.track,
    this.highlight,
  );

  final List<int> values;
  final Color color;
  final Color negativeColor;
  final Color track;
  final int highlight;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final layout = ChartGeometry.bars(values);
    final zeroY = size.height * layout.zero;

    final line = Paint()
      ..color = track
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), line);

    final slot = size.width / values.length;
    final barWidth = slot * 0.5;
    for (var i = 0; i < values.length; i++) {
      final bar = layout.bars[i];
      final h = size.height * bar.fraction;
      final x = slot * i + (slot - barWidth) / 2;
      final base = bar.negative ? negativeColor : color;
      final paint = Paint()
        ..color = i == highlight ? base : base.withValues(alpha: 0.38);
      final rect = bar.negative
          ? Rect.fromLTWH(x, zeroY, barWidth, h)
          : Rect.fromLTWH(x, zeroY - h, barWidth, h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.values != values ||
      old.color != color ||
      old.negativeColor != negativeColor ||
      old.track != track ||
      old.highlight != highlight;
}
