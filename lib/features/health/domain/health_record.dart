/// What kind of measurement a record is.
enum HealthKind { bp, glucose, weight, height, heartRate, sleep, exercise }

enum GlucoseUnit { mgdl, mmol }

enum GlucoseContext { fasting, postMeal, random }

enum Intensity { light, moderate, vigorous }

enum Activity { walking, running, cycling, swimming, gym, yoga, other }

/// One thing the user measured or did. Every record has a moment (UTC) and
/// an optional note. An unsaved record has an empty [id].
///
/// Numbers with decimals are kept as whole "hundredths" (a weight of 72.5 kg
/// is 7250), so adding and comparing never drifts.
sealed class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.recordedAt,
    required this.note,
  });

  final String id;

  /// When it was measured (for sleep: when the user woke up).
  final DateTime recordedAt;
  final String? note;

  HealthKind get kind;
}

class BpRecord extends HealthRecord {
  const BpRecord({
    required super.id,
    required super.recordedAt,
    required super.note,
    required this.systolic,
    required this.diastolic,
    this.pulse,
  });

  final int systolic;
  final int diastolic;
  final int? pulse;

  @override
  HealthKind get kind => HealthKind.bp;
}

class GlucoseRecord extends HealthRecord {
  const GlucoseRecord({
    required super.id,
    required super.recordedAt,
    required super.note,
    required this.valueX100,
    required this.unit,
    required this.context,
  });

  /// In hundredths of [unit].
  final int valueX100;
  final GlucoseUnit unit;
  final GlucoseContext context;

  @override
  HealthKind get kind => HealthKind.glucose;
}

/// Weight (kg), height (cm) or resting heart rate (bpm), by [metric].
class MetricRecord extends HealthRecord {
  const MetricRecord({
    required super.id,
    required super.recordedAt,
    required super.note,
    required this.metric,
    required this.valueX100,
  });

  final HealthKind metric;

  /// In hundredths of kg, cm or bpm.
  final int valueX100;

  @override
  HealthKind get kind => metric;
}

class SleepRecord extends HealthRecord {
  SleepRecord({
    required super.id,
    required super.note,
    required this.startAt,
    required this.endAt,
    this.quality,
  }) : super(recordedAt: endAt);

  final DateTime startAt;
  final DateTime endAt;

  /// 1 (poor) to 5 (very good), or null when not given.
  final int? quality;

  int get minutes => endAt.difference(startAt).inMinutes;

  @override
  HealthKind get kind => HealthKind.sleep;
}

class ExerciseRecord extends HealthRecord {
  const ExerciseRecord({
    required super.id,
    required super.recordedAt,
    required super.note,
    required this.activity,
    required this.minutes,
    required this.intensity,
    this.distanceX100,
    this.caloriesGiven,
  });

  final Activity activity;
  final int minutes;
  final Intensity intensity;

  /// Kilometres in hundredths, if the user gave a distance.
  final int? distanceX100;

  /// Calories the user typed. Null when they left it for us to estimate.
  final int? caloriesGiven;

  @override
  HealthKind get kind => HealthKind.exercise;
}
