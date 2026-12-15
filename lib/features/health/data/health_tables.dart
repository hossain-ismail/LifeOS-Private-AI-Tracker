import 'package:drift/drift.dart';

import '../../../core/database/converters/utc_iso_converter.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/health_record.dart';

/// Blood pressure readings.
@DataClassName('BpRow')
@TableIndex(name: 'bp_records_time', columns: {#recordedAt})
class BpRecords extends Table with BaseColumns {
  IntColumn get systolic => integer()();
  IntColumn get diastolic => integer()();
  IntColumn get pulse => integer().nullable()();
  TextColumn get recordedAt => text().map(const UtcIsoConverter())();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}

/// Blood sugar readings. The unit and the context (fasting...) belong to the
/// value: a number alone means nothing.
@DataClassName('GlucoseRow')
@TableIndex(name: 'glucose_records_time', columns: {#recordedAt})
class GlucoseRecords extends Table with BaseColumns {
  /// In hundredths of [unit].
  IntColumn get valueX100 => integer()();
  TextColumn get unit => textEnum<GlucoseUnit>()();
  TextColumn get context => textEnum<GlucoseContext>()();
  TextColumn get recordedAt => text().map(const UtcIsoConverter())();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}

/// Weight (kg), height (cm) and heart rate (bpm): one number each.
@DataClassName('MetricRow')
@TableIndex(name: 'health_metrics_time', columns: {#metricType, #recordedAt})
class HealthMetrics extends Table with BaseColumns {
  /// `weight`, `height` or `heartRate`. Never rename these.
  TextColumn get metricType => textEnum<HealthKind>()();

  /// In hundredths of the unit.
  IntColumn get valueX100 => integer()();
  TextColumn get recordedAt => text().map(const UtcIsoConverter())();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}

/// A night's sleep. "recordedAt" of the record is [endAt] (waking up).
@DataClassName('SleepRow')
@TableIndex(name: 'sleep_records_time', columns: {#endAt})
class SleepRecords extends Table with BaseColumns {
  TextColumn get startAt => text().map(const UtcIsoConverter())();
  TextColumn get endAt => text().map(const UtcIsoConverter())();
  IntColumn get quality => integer().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}

@DataClassName('ExerciseRow')
@TableIndex(name: 'exercise_records_time', columns: {#recordedAt})
class ExerciseRecords extends Table with BaseColumns {
  TextColumn get activity => textEnum<Activity>()();
  IntColumn get durationMin => integer()();
  TextColumn get intensity => textEnum<Intensity>()();

  /// Kilometres in hundredths, when given.
  IntColumn get distanceX100 => integer().nullable()();

  /// Calories the user typed; null when we estimate them.
  IntColumn get caloriesKcal => integer().nullable()();
  TextColumn get recordedAt => text().map(const UtcIsoConverter())();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}
