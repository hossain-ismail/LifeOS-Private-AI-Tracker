import 'package:flutter/material.dart';

import '../../domain/health_trends.dart';

/// Lines through points over time. It only draws; the dates and numbers are
/// written as text by the caller, and [semanticLabel] says the whole picture
/// to a screen reader.
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.series,
    required this.colors,
    required this.from,
    required this.to,
    required this.height,
    required this.grid,
    required this.semanticLabel,
  });

  final List<List<TrendPoint>> series;
  final List<Color> colors;
  final DateTime from;
  final DateTime to;
  final double height;
  final Color grid;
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
          child: CustomPaint(painter: _Painter(series, colors, from, to, grid)),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.series, this.colors, this.from, this.to, this.grid);

  final List<List<TrendPoint>> series;
  final List<Color> colors;
  final DateTime from;
  final DateTime to;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    // Room at the sides so a dot on the edge is not cut.
    const pad = 6.0;
    final w = size.width - pad * 2;
    final layout = LineChartGeometry.layout(series, from, to);
    for (var s = 0; s < layout.length; s++) {
      final color = colors[s % colors.length];
      final pts = [
        for (final p in layout[s]) Offset(pad + w * p.x, size.height * p.y),
      ];
      if (pts.length > 1) {
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (final p in pts.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeJoin = StrokeJoin.round,
        );
      }
      for (final p in pts) {
        canvas.drawCircle(p, 3.6, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.series != series ||
      old.colors != colors ||
      old.from != from ||
      old.to != to ||
      old.grid != grid;
}
