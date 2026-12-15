import 'dart:math' as math;

/// Where the parts of a chart go. Only numbers, so it can be tested without
/// drawing anything.
abstract class ChartGeometry {
  /// The arcs of a donut for [values]: each starts where the last ended, the
  /// first at the top (12 o'clock). The sweeps add up to a full circle.
  /// Empty when there is nothing to draw.
  static List<({double start, double sweep})> donut(List<int> values) {
    final total = values.fold<int>(0, (a, b) => a + (b > 0 ? b : 0));
    if (total <= 0) return const [];
    final arcs = <({double start, double sweep})>[];
    var start = -math.pi / 2;
    for (final v in values) {
      if (v <= 0) continue;
      final sweep = 2 * math.pi * v / total;
      arcs.add((start: start, sweep: sweep));
      start += sweep;
    }
    return arcs;
  }

  /// Bars for [values], some of which may be negative (a month with more
  /// spent than earned). Each bar's [BarSpec.fraction] is its height as a
  /// fraction of the chart's full height, 0 to 1, and [zero] is how far down
  /// the chart the zero line sits (0 is the top, 1 the bottom): at the bottom
  /// when nothing is negative.
  static ({List<BarSpec> bars, double zero}) bars(List<int> values) {
    final highest = values.fold<int>(0, (m, v) => v > m ? v : m);
    final lowest = values.fold<int>(0, (m, v) => v < m ? v : m);
    final span = highest - lowest;
    if (span <= 0) {
      return (
        bars: [for (final _ in values) const BarSpec(0, negative: false)],
        zero: 1,
      );
    }
    return (
      bars: [for (final v in values) BarSpec(v.abs() / span, negative: v < 0)],
      zero: highest / span,
    );
  }
}

class BarSpec {
  const BarSpec(this.fraction, {required this.negative});

  /// Height as a fraction of the whole chart height.
  final double fraction;

  /// Drawn below the zero line instead of above it.
  final bool negative;
}
