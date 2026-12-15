import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/converters/utc_iso_converter.dart';
import '../domain/health_record.dart';
import 'health_tables.dart';

part 'health_dao.g.dart';

/// Database access for all health tables. It knows rows, not the domain.
@DriftAccessor(
  tables: [
    BpRecords,
    GlucoseRecords,
    HealthMetrics,
    SleepRecords,
    ExerciseRecords,
  ],
)
class HealthDao extends DatabaseAccessor<AppDatabase> with _$HealthDaoMixin {
  HealthDao(super.attachedDatabase);

  static const _time = UtcIsoConverter();

  Expression<bool> _within(
    GeneratedColumn<String> column,
    DateTime from,
    DateTime to,
  ) =>
      column.isBiggerOrEqualValue(_time.toSql(from)) &
      column.isSmallerThanValue(_time.toSql(to));

  Stream<List<BpRow>> watchBp(DateTime from, DateTime to) =>
      (select(bpRecords)..where(
            (r) => r.deletedAt.isNull() & _within(r.recordedAt, from, to),
          ))
          .watch();

  Stream<List<GlucoseRow>> watchGlucose(DateTime from, DateTime to) =>
      (select(glucoseRecords)..where(
            (r) => r.deletedAt.isNull() & _within(r.recordedAt, from, to),
          ))
          .watch();

  Stream<List<MetricRow>> watchMetrics(DateTime from, DateTime to) =>
      (select(healthMetrics)..where(
            (r) => r.deletedAt.isNull() & _within(r.recordedAt, from, to),
          ))
          .watch();

  Stream<List<SleepRow>> watchSleep(DateTime from, DateTime to) => (select(
    sleepRecords,
  )..where((r) => r.deletedAt.isNull() & _within(r.endAt, from, to))).watch();

  Stream<List<ExerciseRow>> watchExercise(DateTime from, DateTime to) =>
      (select(exerciseRecords)..where(
            (r) => r.deletedAt.isNull() & _within(r.recordedAt, from, to),
          ))
          .watch();

  /// The newest live row of a table (by its time column), as a stream.
  Stream<BpRow?> watchLatestBp() =>
      (select(bpRecords)
            ..where((r) => r.deletedAt.isNull())
            ..orderBy([(r) => OrderingTerm.desc(r.recordedAt)])
            ..limit(1))
          .watchSingleOrNull();

  Stream<GlucoseRow?> watchLatestGlucose() =>
      (select(glucoseRecords)
            ..where((r) => r.deletedAt.isNull())
            ..orderBy([(r) => OrderingTerm.desc(r.recordedAt)])
            ..limit(1))
          .watchSingleOrNull();

  Stream<MetricRow?> watchLatestMetric(HealthKind type) =>
      (select(healthMetrics)
            ..where(
              (r) => r.deletedAt.isNull() & r.metricType.equalsValue(type),
            )
            ..orderBy([(r) => OrderingTerm.desc(r.recordedAt)])
            ..limit(1))
          .watchSingleOrNull();

  Stream<SleepRow?> watchLatestSleep() =>
      (select(sleepRecords)
            ..where((r) => r.deletedAt.isNull())
            ..orderBy([(r) => OrderingTerm.desc(r.endAt)])
            ..limit(1))
          .watchSingleOrNull();

  Stream<ExerciseRow?> watchLatestExercise() =>
      (select(exerciseRecords)
            ..where((r) => r.deletedAt.isNull())
            ..orderBy([(r) => OrderingTerm.desc(r.recordedAt)])
            ..limit(1))
          .watchSingleOrNull();
}
