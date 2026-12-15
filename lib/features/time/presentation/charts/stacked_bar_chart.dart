import 'package:flutter/material.dart';

import 'stacked_bar_geometry.dart';

/// Bars that are each made of coloured parts stacked from the bottom. It only
/// draws; the day names and the times are written as text by the caller, and
/// [semanticLabel] says the whole picture to a screen reader.
class StackedBarChart extends StatelessWidget {
  const StackedBarChart({
    super.key,
    required this.stacks,
    required this.colors,
    required this.height,
    required this.track,
    required this.semanticLabel,
  });

  /// One list of minutes per bar; [colors] has one colour per list entry.
  final List<List<int>> stacks;
  final List<Color> colors;
  final double height;
  final Color track;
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
          child: CustomPaint(painter: _Painter(stacks, colors, track)),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.stacks, this.colors, this.track);

  final List<List<int>> stacks;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    if (stacks.isEmpty) return;
    final base = Paint()
      ..color = track
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      base,
    );

    final layout = StackedBarGeometry.layout(stacks);
    final slot = size.width / stacks.length;
    final barWidth = slot * 0.56;
    for (var bar = 0; bar < layout.length; bar++) {
      final x = slot * bar + (slot - barWidth) / 2;
      final segments = layout[bar];
      for (var s = 0; s < segments.length; s++) {
        final seg = segments[s];
        final bottom = size.height * (1 - seg.from);
        final top = bottom - size.height * seg.height;
        final rect = Rect.fromLTRB(x, top, x + barWidth, bottom);
        // Only the top segment has rounded corners.
        final isTop = s == segments.length - 1;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: isTop ? const Radius.circular(5) : Radius.zero,
            topRight: isTop ? const Radius.circular(5) : Radius.zero,
          ),
          Paint()..color = colors[seg.index % colors.length],
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.stacks != stacks || old.colors != colors || old.track != track;
}
