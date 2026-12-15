import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/finance/presentation/charts/chart_geometry.dart';

void main() {
  group('donut arcs', () {
    test('start at the top and add up to a full circle', () {
      final arcs = ChartGeometry.donut([1, 1, 2]);
      expect(arcs.first.start, closeTo(-math.pi / 2, 1e-9));
      expect(arcs.fold(0.0, (a, b) => a + b.sweep), closeTo(2 * math.pi, 1e-9));
    });

    test('each arc starts where the last one ended', () {
      final arcs = ChartGeometry.donut([30, 20, 50]);
      for (var i = 1; i < arcs.length; i++) {
        expect(
          arcs[i].start,
          closeTo(arcs[i - 1].start + arcs[i - 1].sweep, 1e-9),
        );
      }
    });

    test('the size of an arc follows its share', () {
      final arcs = ChartGeometry.donut([1, 3]);
      expect(arcs[0].sweep, closeTo(math.pi / 2, 1e-9), reason: 'a quarter');
      expect(
        arcs[1].sweep,
        closeTo(3 * math.pi / 2, 1e-9),
        reason: 'three quarters',
      );
    });

    test('one value is the full circle', () {
      final arcs = ChartGeometry.donut([42]);
      expect(arcs.single.sweep, closeTo(2 * math.pi, 1e-9));
    });

    test('zeros are skipped and nothing gives no arcs', () {
      expect(ChartGeometry.donut([0, 5, 0]), hasLength(1));
      expect(ChartGeometry.donut([]), isEmpty);
      expect(ChartGeometry.donut([0, 0]), isEmpty);
    });

    test('huge amounts do not break it', () {
      final arcs = ChartGeometry.donut([999999999999, 999999999999]);
      expect(arcs.fold(0.0, (a, b) => a + b.sweep), closeTo(2 * math.pi, 1e-9));
    });
  });

  group('bars', () {
    test('heights follow the values, the tallest is the full height', () {
      final r = ChartGeometry.bars([100, 50, 0]);
      expect(r.bars[0].fraction, closeTo(1.0, 1e-9));
      expect(r.bars[1].fraction, closeTo(0.5, 1e-9));
      expect(r.bars[2].fraction, 0);
      expect(r.zero, closeTo(1.0, 1e-9), reason: 'zero line at the bottom');
      expect(r.bars.any((b) => b.negative), isFalse);
    });

    test('negative bars go below a zero line placed by the numbers', () {
      // +100 and -100: the zero line is in the middle.
      final r = ChartGeometry.bars([100, -100]);
      expect(r.zero, closeTo(0.5, 1e-9));
      expect(r.bars[0].fraction, closeTo(0.5, 1e-9));
      expect(r.bars[1].negative, isTrue);
      expect(r.bars[1].fraction, closeTo(0.5, 1e-9));
    });

    test('mostly negative: the zero line is near the top', () {
      final r = ChartGeometry.bars([10, -90]);
      expect(r.zero, closeTo(0.1, 1e-9));
      expect(r.bars[1].fraction, closeTo(0.9, 1e-9));
    });

    test('every bar fits inside the chart', () {
      final r = ChartGeometry.bars([700, -300, 120, -50, 0, 999]);
      for (final b in r.bars) {
        expect(b.fraction, inInclusiveRange(0, 1));
      }
      // Above the line plus below the line never needs more than the height.
      final up = r.bars
          .where((b) => !b.negative)
          .map((b) => b.fraction)
          .reduce(math.max);
      final down = r.bars
          .where((b) => b.negative)
          .map((b) => b.fraction)
          .fold(0.0, math.max);
      expect(up + down, closeTo(1.0, 1e-9));
    });

    test('all zeros or nothing: flat, no divide by zero', () {
      final r = ChartGeometry.bars([0, 0, 0]);
      expect(r.bars.every((b) => b.fraction == 0), isTrue);
      expect(r.zero, 1);
      expect(ChartGeometry.bars([]).bars, isEmpty);
    });
  });
}
