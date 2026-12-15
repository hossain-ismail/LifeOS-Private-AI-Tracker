import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/time/presentation/charts/stacked_bar_geometry.dart';

void main() {
  test('the tallest bar fills the chart; the others are in proportion', () {
    final l = StackedBarGeometry.layout([
      [60, 40], // 100: full height
      [50], // half
      [25, 25], // half, in two parts
    ]);
    expect(l[0].map((s) => s.height), [0.6, 0.4]);
    expect(l[1].single.height, 0.5);
    expect(l[2].map((s) => s.height), [0.25, 0.25]);
  });

  test('each part starts where the one below it ends', () {
    final l = StackedBarGeometry.layout([
      [10, 30, 60],
    ]);
    expect(l[0][0].from, 0);
    expect(l[0][1].from, closeTo(0.1, 1e-9));
    expect(l[0][2].from, closeTo(0.4, 1e-9));
    final top = l[0].last;
    expect(top.from + top.height, closeTo(1.0, 1e-9));
  });

  test('parts keep their colour index when one in the middle is zero', () {
    final l = StackedBarGeometry.layout([
      [10, 0, 30],
    ]);
    expect(l[0].map((s) => s.index), [0, 2]);
    expect(l[0][1].from, closeTo(0.25, 1e-9));
  });

  test('an empty chart, or all zeros, has no parts at all', () {
    expect(StackedBarGeometry.layout([]), isEmpty);
    final z = StackedBarGeometry.layout([
      [0, 0],
      [],
    ]);
    expect(z.every((b) => b.isEmpty), isTrue);
    expect(z, hasLength(2));
  });

  test('negative values are ignored', () {
    final l = StackedBarGeometry.layout([
      [-5, 10],
    ]);
    expect(l[0].single.index, 1);
    expect(l[0].single.height, 1.0);
  });

  test('no bar is ever taller than the chart', () {
    final l = StackedBarGeometry.layout([
      [1, 2, 3],
      [100, 200, 300],
      [7],
    ]);
    for (final bar in l) {
      for (final s in bar) {
        expect(s.from + s.height, lessThanOrEqualTo(1.0 + 1e-9));
        expect(s.height, greaterThan(0));
      }
    }
  });
}
