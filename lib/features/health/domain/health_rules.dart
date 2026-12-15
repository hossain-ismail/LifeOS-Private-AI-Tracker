import 'package:characters/characters.dart';

import 'health_record.dart';

/// Why a record was refused.
enum HealthError {
  systolicRange,
  diastolicRange,
  pulseRange,
  bpOrder,
  glucoseRange,
  weightRange,
  heightRange,
  heartRateRange,
  sleepOrder,
  sleepTooLong,
  qualityRange,
  durationRange,
  distanceRange,
  caloriesRange,
  noteTooLong,
  futureTime,
  notFound,
}

class HealthException implements Exception {
  const HealthException(this.error);
  final HealthError error;

  @override
  String toString() => 'HealthException($error)';
}

/// What a believable value is. These only catch typing slips (a missing
/// digit, a wrong unit); they never judge whether a value is healthy.
abstract class HealthRules {
  static const int maxNoteLength = 200;

  static bool _in(int v, int lo, int hi) => v >= lo && v <= hi;

  /// The first problem with [r] as of [now] (UTC), or null.
  static HealthError? problem(HealthRecord r, DateTime now) {
    // A little room for a clock a minute or two ahead.
    if (r.recordedAt.isAfter(now.add(const Duration(minutes: 5)))) {
      return HealthError.futureTime;
    }
    final note = r.note;
    if (note != null && note.trim().characters.length > maxNoteLength) {
      return HealthError.noteTooLong;
    }
    return switch (r) {
      BpRecord() => _bp(r),
      GlucoseRecord() => _glucose(r),
      MetricRecord() => _metric(r),
      SleepRecord() => _sleep(r),
      ExerciseRecord() => _exercise(r),
    };
  }

  static HealthError? _bp(BpRecord r) {
    if (!_in(r.systolic, 50, 300)) return HealthError.systolicRange;
    if (!_in(r.diastolic, 30, 200)) return HealthError.diastolicRange;
    if (r.systolic <= r.diastolic) return HealthError.bpOrder;
    final p = r.pulse;
    if (p != null && !_in(p, 20, 250)) return HealthError.pulseRange;
    return null;
  }

  static HealthError? _glucose(GlucoseRecord r) {
    final ok = r.unit == GlucoseUnit.mgdl
        ? _in(r.valueX100, 1000, 100000) // 10 to 1000 mg/dL
        : _in(r.valueX100, 50, 5500); // 0.5 to 55 mmol/L
    return ok ? null : HealthError.glucoseRange;
  }

  static HealthError? _metric(MetricRecord r) {
    switch (r.metric) {
      case HealthKind.weight:
        return _in(r.valueX100, 100, 50000) ? null : HealthError.weightRange;
      case HealthKind.height:
        return _in(r.valueX100, 3000, 27200) ? null : HealthError.heightRange;
      case HealthKind.heartRate:
        return _in(r.valueX100, 2000, 25000)
            ? null
            : HealthError.heartRateRange;
      default:
        return HealthError.notFound;
    }
  }

  static HealthError? _sleep(SleepRecord r) {
    if (!r.endAt.isAfter(r.startAt)) return HealthError.sleepOrder;
    if (r.minutes > 24 * 60) return HealthError.sleepTooLong;
    final q = r.quality;
    if (q != null && !_in(q, 1, 5)) return HealthError.qualityRange;
    return null;
  }

  static HealthError? _exercise(ExerciseRecord r) {
    if (!_in(r.minutes, 1, 1440)) return HealthError.durationRange;
    final d = r.distanceX100;
    if (d != null && !_in(d, 1, 100000)) return HealthError.distanceRange;
    final c = r.caloriesGiven;
    if (c != null && !_in(c, 1, 20000)) return HealthError.caloriesRange;
    return null;
  }
}
