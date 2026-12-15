import 'health_math.dart';
import 'health_record.dart';

/// How far back a trend looks.
enum TrendRange {
  week(7),
  month(30),
  quarter(90),
  year(365);

  const TrendRange(this.days);
  final int days;
}

/// One value at one moment.
class TrendPoint {
  const TrendPoint(this.at, this.valueX100);

  final DateTime at;

  /// In hundredths of the series' unit.
  final int valueX100;
}

/// The summary numbers of a series. All in hundredths of the unit.
class TrendStats {
  const TrendStats({
    required this.count,
    required this.sum,
    required this.latest,
    required this.average,
    required this.lowest,
    required this.highest,
  });

  final int count;

  /// All the values added up; kept so a rounded average is worked out from
  /// the exact mean, not from an average that was already rounded.
  final int sum;
  final int latest;
  final int average;
  final int lowest;
  final int highest;

  /// The same numbers with the average rounded (half up) to a whole unit, for
  /// measurements that are always whole, like mmHg or beats per minute.
  TrendStats wholeAverage() => TrendStats(
    count: count,
    sum: sum,
    latest: latest,
    // Rounded half up to a whole unit (a multiple of 100), from the exact mean.
    average: (sum * 2 + 100 * count) ~/ (200 * count) * 100,
    lowest: lowest,
    highest: highest,
  );

  /// Null when there are no points.
  static TrendStats? of(List<TrendPoint> points) {
    if (points.isEmpty) return null;
    final sorted = [...points]..sort((a, b) => a.at.compareTo(b.at));
    var sum = 0;
    var lo = sorted.first.valueX100;
    var hi = lo;
    for (final p in sorted) {
      sum += p.valueX100;
      if (p.valueX100 < lo) lo = p.valueX100;
      if (p.valueX100 > hi) hi = p.valueX100;
    }
    final n = sorted.length;
    return TrendStats(
      count: n,
      sum: sum,
      latest: sorted.last.valueX100,
      // Rounded half up, in whole hundredths.
      average: (sum * 2 + n) ~/ (2 * n),
      lowest: lo,
      highest: hi,
    );
  }
}

/// Series for the charts, picked out of the records.
abstract class HealthTrends {
  static List<TrendPoint> _sorted(Iterable<TrendPoint> points) =>
      [...points]..sort((a, b) => a.at.compareTo(b.at));

  static bool _in(HealthRecord r, DateTime from, DateTime to) =>
      !r.recordedAt.isBefore(from) && r.recordedAt.isBefore(to);

  /// Top and bottom numbers, in whole mmHg (as hundredths).
  static ({List<TrendPoint> systolic, List<TrendPoint> diastolic}) bp(
    Iterable<HealthRecord> records,
    DateTime from,
    DateTime to,
  ) {
    final list = [
      for (final r in records)
        if (r is BpRecord && _in(r, from, to)) r,
    ];
    return (
      systolic: _sorted([
        for (final r in list) TrendPoint(r.recordedAt, r.systolic * 100),
      ]),
      diastolic: _sorted([
        for (final r in list) TrendPoint(r.recordedAt, r.diastolic * 100),
      ]),
    );
  }

  /// Blood sugar in [unit]; readings typed in the other unit are converted, so
  /// they sit on one line.
  static List<TrendPoint> glucose(
    Iterable<HealthRecord> records,
    DateTime from,
    DateTime to,
    GlucoseUnit unit,
  ) => _sorted([
    for (final r in records)
      if (r is GlucoseRecord && _in(r, from, to))
        TrendPoint(r.recordedAt, HealthMath.glucoseIn(r, unit)),
  ]);

  /// Weight, heart rate or height.
  static List<TrendPoint> metric(
    Iterable<HealthRecord> records,
    HealthKind kind,
    DateTime from,
    DateTime to,
  ) => _sorted([
    for (final r in records)
      if (r is MetricRecord && r.metric == kind && _in(r, from, to))
        TrendPoint(r.recordedAt, r.valueX100),
  ]);
}

/// Where the points of a line chart go: numbers only, so it can be tested
/// without drawing.
abstract class LineChartGeometry {
  /// For each series, its points as (x, y) fractions of the chart (0 to 1;
  /// x grows to the right with time, y grows downwards so the biggest value
  /// is at the top, 0). The scale is shared by all series, from the lowest to
  /// the highest value with a little room above and below. A flat chart (one
  /// value only) sits in the middle.
  static List<List<({double x, double y})>> layout(
    List<List<TrendPoint>> series,
    DateTime from,
    DateTime to,
  ) {
    final all = [for (final s in series) ...s];
    if (all.isEmpty) return [for (final _ in series) const []];
    var lo = all.first.valueX100;
    var hi = lo;
    for (final p in all) {
      if (p.valueX100 < lo) lo = p.valueX100;
      if (p.valueX100 > hi) hi = p.valueX100;
    }
    final span = hi - lo;
    final totalMs = to.difference(from).inMilliseconds;
    double x(DateTime t) {
      if (totalMs <= 0) return 0.5;
      return (t.difference(from).inMilliseconds / totalMs).clamp(0.0, 1.0);
    }

    double y(int v) {
      if (span == 0) return 0.5;
      // 8% of room above and below.
      return 0.08 + 0.84 * (hi - v) / span;
    }

    return [
      for (final s in series)
        [for (final p in s) (x: x(p.at), y: y(p.valueX100))],
    ];
  }
}
