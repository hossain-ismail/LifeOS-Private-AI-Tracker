import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/domain/health_math.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_trends.dart';

final to = DateTime.utc(2026, 12, 14);
final from = to.subtract(const Duration(days: 30));
DateTime day(int d, [int h = 8]) => DateTime.utc(2026, 12, d, h);

BpRecord bp(int d, int s, int di) => BpRecord(
  id: 'b$d$s',
  recordedAt: day(d),
  note: null,
  systolic: s,
  diastolic: di,
);

GlucoseRecord glucose(int d, int x100, GlucoseUnit u) => GlucoseRecord(
  id: 'g$d',
  recordedAt: day(d),
  note: null,
  valueX100: x100,
  unit: u,
  context: GlucoseContext.fasting,
);

MetricRecord metric(HealthKind k, int d, int x100) => MetricRecord(
  id: 'm$k$d',
  recordedAt: day(d),
  note: null,
  metric: k,
  valueX100: x100,
);

List<TrendPoint> pts(List<int> v) => [
  for (var i = 0; i < v.length; i++) TrendPoint(day(1 + i), v[i]),
];

void main() {
  group('picking a series out of the records', () {
    test('blood pressure: both numbers, oldest first', () {
      final r = HealthTrends.bp([bp(10, 130, 85), bp(3, 120, 80)], from, to);
      expect(r.systolic.map((p) => p.valueX100), [12000, 13000]);
      expect(r.diastolic.map((p) => p.valueX100), [8000, 8500]);
      expect(r.systolic.first.at, day(3));
    });

    test('only records inside the period, start included and end left out', () {
      final records = [
        BpRecord(
          id: 'a',
          recordedAt: from,
          note: null,
          systolic: 111,
          diastolic: 71,
        ),
        BpRecord(
          id: 'b',
          recordedAt: to,
          note: null,
          systolic: 122,
          diastolic: 82,
        ),
        BpRecord(
          id: 'c',
          recordedAt: from.subtract(const Duration(seconds: 1)),
          note: null,
          systolic: 133,
          diastolic: 93,
        ),
      ];
      final r = HealthTrends.bp(records, from, to);
      expect(r.systolic.map((p) => p.valueX100), [11100]);
    });

    test('other kinds of record are ignored', () {
      final r = HealthTrends.bp([metric(HealthKind.weight, 5, 7000)], from, to);
      expect(r.systolic, isEmpty);
    });

    test('weight, heart rate and height are kept apart', () {
      final records = [
        metric(HealthKind.weight, 5, 7200),
        metric(HealthKind.heartRate, 5, 7000),
        metric(HealthKind.weight, 9, 7100),
      ];
      expect(
        HealthTrends.metric(
          records,
          HealthKind.weight,
          from,
          to,
        ).map((p) => p.valueX100),
        [7200, 7100],
      );
      expect(
        HealthTrends.metric(
          records,
          HealthKind.heartRate,
          from,
          to,
        ).map((p) => p.valueX100),
        [7000],
      );
      expect(
        HealthTrends.metric(records, HealthKind.height, from, to),
        isEmpty,
      );
    });
  });

  group('glucose in one unit', () {
    final mixed = [
      glucose(2, 9500, GlucoseUnit.mgdl),
      glucose(4, 550, GlucoseUnit.mmol),
    ];

    test('in mg/dL the mmol/L reading is converted: 5.5 is about 99.09', () {
      final s = HealthTrends.glucose(mixed, from, to, GlucoseUnit.mgdl);
      expect(s.map((p) => p.valueX100), [9500, 9909]);
    });

    test('in mmol/L the mg/dL reading is converted: 95 is about 5.27', () {
      final s = HealthTrends.glucose(mixed, from, to, GlucoseUnit.mmol);
      expect(s.map((p) => p.valueX100), [527, 550]);
    });

    test('a reading already in the unit is left exactly as typed', () {
      expect(
        HealthMath.glucoseIn(
          glucose(1, 612, GlucoseUnit.mmol),
          GlucoseUnit.mmol,
        ),
        612,
      );
      expect(
        HealthMath.glucoseIn(
          glucose(1, 9876, GlucoseUnit.mgdl),
          GlucoseUnit.mgdl,
        ),
        9876,
      );
    });

    test('there and back stays within a hundredth or two', () {
      final r = glucose(1, 700, GlucoseUnit.mmol); // 7.00
      final mg = HealthMath.glucoseIn(r, GlucoseUnit.mgdl);
      final back = HealthMath.glucoseIn(
        glucose(1, mg, GlucoseUnit.mgdl),
        GlucoseUnit.mmol,
      );
      expect((back - 700).abs(), lessThanOrEqualTo(1));
    });
  });

  group('the numbers under a chart', () {
    test('no points, no numbers', () {
      expect(TrendStats.of(const []), isNull);
    });

    test('one point is its own latest, average, lowest and highest', () {
      final s = TrendStats.of(pts([7200]))!;
      expect(
        [s.count, s.latest, s.average, s.lowest, s.highest],
        [1, 7200, 7200, 7200, 7200],
      );
    });

    test('several points', () {
      final s = TrendStats.of(pts([7400, 7000, 7200, 7100]))!;
      expect(s.count, 4);
      expect(s.latest, 7100, reason: 'the newest by time, not the biggest');
      expect(s.lowest, 7000);
      expect(s.highest, 7400);
      expect(s.average, 7175);
    });

    test('the latest is by time even if the list is out of order', () {
      final s = TrendStats.of([
        TrendPoint(day(9), 100),
        TrendPoint(day(2), 500),
        TrendPoint(day(5), 300),
      ])!;
      expect(s.latest, 100);
    });

    test('whole-number kinds round the average to a whole unit', () {
      // 78.33 -> 78, 78.5 -> 79, 78.49 -> 78 (in hundredths).
      expect(
        TrendStats.of(pts([7800, 7800, 7900]))!.wholeAverage().average,
        7800,
      );
      expect(TrendStats.of(pts([7800, 7900]))!.wholeAverage().average, 7900);
      expect(TrendStats.of(pts([7800, 7899]))!.wholeAverage().average, 7800);
      final s = TrendStats.of(pts([7800, 8000, 7500]))!.wholeAverage();
      expect([s.count, s.latest, s.lowest, s.highest], [3, 7500, 7500, 8000]);
    });

    test('the average is rounded half up', () {
      expect(TrendStats.of(pts([100, 101]))!.average, 101); // 100.5
      expect(TrendStats.of(pts([100, 100, 101]))!.average, 100); // 100.33
      expect(TrendStats.of(pts([100, 101, 101]))!.average, 101); // 100.67
    });
  });

  group('where the points go', () {
    final start = DateTime.utc(2026, 12, 1);
    final end = DateTime.utc(2026, 12, 11);
    TrendPoint at(int d, int v) => TrendPoint(DateTime.utc(2026, 12, d), v);

    test('time runs left to right across the whole period', () {
      final l = LineChartGeometry.layout(
        [
          [at(1, 10), at(6, 20), at(11, 30)],
        ],
        start,
        end,
      );
      expect(l[0].map((p) => p.x), [0.0, 0.5, 1.0]);
    });

    test('the biggest value is at the top, the smallest at the bottom', () {
      final l = LineChartGeometry.layout(
        [
          [at(1, 10), at(6, 20), at(11, 30)],
        ],
        start,
        end,
      );
      expect(l[0][2].y, lessThan(l[0][1].y));
      expect(l[0][1].y, lessThan(l[0][0].y));
      expect(l[0][2].y, closeTo(0.08, 1e-9));
      expect(l[0][0].y, closeTo(0.92, 1e-9));
      expect(l[0][1].y, closeTo(0.5, 1e-9));
    });

    test('series share one scale, so two lines can be compared', () {
      final l = LineChartGeometry.layout(
        [
          [at(1, 120)],
          [at(1, 80)],
        ],
        start,
        end,
      );
      expect(l[0][0].y, lessThan(l[1][0].y));
      expect(l[0][0].y, closeTo(0.08, 1e-9));
      expect(l[1][0].y, closeTo(0.92, 1e-9));
    });

    test('one value, or all the same, sits in the middle', () {
      expect(
        LineChartGeometry.layout(
          [
            [at(5, 7)],
          ],
          start,
          end,
        )[0][0].y,
        0.5,
      );
      expect(
        LineChartGeometry.layout(
          [
            [at(2, 7), at(8, 7)],
          ],
          start,
          end,
        )[0].map((p) => p.y),
        [0.5, 0.5],
      );
    });

    test('nothing at all gives empty lines, one per series', () {
      final l = LineChartGeometry.layout([[], []], start, end);
      expect(l, hasLength(2));
      expect(l.every((s) => s.isEmpty), isTrue);
    });

    test(
      'a point outside the period is held at the edge, never off the chart',
      () {
        final l = LineChartGeometry.layout(
          [
            [at(1, 5), TrendPoint(DateTime.utc(2027), 9)],
          ],
          start,
          end,
        );
        expect(l[0].every((p) => p.x >= 0 && p.x <= 1), isTrue);
      },
    );

    test('a period of no length does not divide by zero', () {
      final l = LineChartGeometry.layout(
        [
          [at(1, 5)],
        ],
        start,
        start,
      );
      expect(l[0][0].x, 0.5);
    });
  });
}
