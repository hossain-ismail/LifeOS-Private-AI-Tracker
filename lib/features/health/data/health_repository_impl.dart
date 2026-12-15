import 'dart:async';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/health_record.dart';
import '../domain/health_repository.dart';
import 'health_dao.dart';

BpRecord _bp(BpRow r) => BpRecord(
  id: r.id,
  recordedAt: r.recordedAt,
  note: r.note,
  systolic: r.systolic,
  diastolic: r.diastolic,
  pulse: r.pulse,
);

GlucoseRecord _glucose(GlucoseRow r) => GlucoseRecord(
  id: r.id,
  recordedAt: r.recordedAt,
  note: r.note,
  valueX100: r.valueX100,
  unit: r.unit,
  context: r.context,
);

MetricRecord _metric(MetricRow r) => MetricRecord(
  id: r.id,
  recordedAt: r.recordedAt,
  note: r.note,
  metric: r.metricType,
  valueX100: r.valueX100,
);

SleepRecord _sleep(SleepRow r) => SleepRecord(
  id: r.id,
  note: r.note,
  startAt: r.startAt,
  endAt: r.endAt,
  quality: r.quality,
);

ExerciseRecord _exercise(ExerciseRow r) => ExerciseRecord(
  id: r.id,
  recordedAt: r.recordedAt,
  note: r.note,
  activity: r.activity,
  minutes: r.durationMin,
  intensity: r.intensity,
  distanceX100: r.distanceX100,
  caloriesGiven: r.caloriesKcal,
);

class HealthRepositoryImpl implements HealthRepository {
  HealthRepositoryImpl(this._db) : _dao = _db.healthDao;

  final AppDatabase _db;
  final HealthDao _dao;

  /// Newest first; records at the same moment keep a fixed order by id.
  static int _newestFirst(HealthRecord a, HealthRecord b) {
    final byTime = b.recordedAt.compareTo(a.recordedAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  /// Emits the lists of several streams joined together whenever any of them
  /// changes, once each has emitted.
  static Stream<List<T>> _join<T>(List<Stream<List<T>>> sources) {
    late StreamController<List<T>> controller;
    final latest = List<List<T>?>.filled(sources.length, null);
    final subscriptions = <StreamSubscription<List<T>>>[];

    void emit() {
      if (latest.any((l) => l == null)) return;
      controller.add([for (final l in latest) ...l!]);
    }

    controller = StreamController<List<T>>(
      onListen: () {
        for (var i = 0; i < sources.length; i++) {
          subscriptions.add(
            sources[i].listen((list) {
              latest[i] = list;
              emit();
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final s in subscriptions) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }

  @override
  Stream<List<HealthRecord>> watchRange(DateTime fromUtc, DateTime toUtc) =>
      _join<HealthRecord>([
        _dao.watchBp(fromUtc, toUtc).map((l) => l.map(_bp).toList()),
        _dao.watchGlucose(fromUtc, toUtc).map((l) => l.map(_glucose).toList()),
        _dao.watchMetrics(fromUtc, toUtc).map((l) => l.map(_metric).toList()),
        _dao.watchSleep(fromUtc, toUtc).map((l) => l.map(_sleep).toList()),
        _dao
            .watchExercise(fromUtc, toUtc)
            .map((l) => l.map(_exercise).toList()),
      ]).map((all) => all..sort(_newestFirst));

  @override
  Stream<Map<HealthKind, HealthRecord>> watchLatest() =>
      _join<MapEntry<HealthKind, HealthRecord>>([
        _dao.watchLatestBp().map(
          (r) => [if (r != null) MapEntry(HealthKind.bp, _bp(r))],
        ),
        _dao.watchLatestGlucose().map(
          (r) => [if (r != null) MapEntry(HealthKind.glucose, _glucose(r))],
        ),
        for (final k in [
          HealthKind.weight,
          HealthKind.height,
          HealthKind.heartRate,
        ])
          _dao
              .watchLatestMetric(k)
              .map((r) => [if (r != null) MapEntry(k, _metric(r))]),
        _dao.watchLatestSleep().map(
          (r) => [if (r != null) MapEntry(HealthKind.sleep, _sleep(r))],
        ),
        _dao.watchLatestExercise().map(
          (r) => [if (r != null) MapEntry(HealthKind.exercise, _exercise(r))],
        ),
      ]).map((entries) => Map.fromEntries(entries));

  @override
  Future<HealthRecord?> byId(HealthKind kind, String id) async {
    switch (kind) {
      case HealthKind.bp:
        final r =
            await (_db.select(_db.bpRecords)
                  ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
                .getSingleOrNull();
        return r == null ? null : _bp(r);
      case HealthKind.glucose:
        final r =
            await (_db.select(_db.glucoseRecords)
                  ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
                .getSingleOrNull();
        return r == null ? null : _glucose(r);
      case HealthKind.weight:
      case HealthKind.height:
      case HealthKind.heartRate:
        final r =
            await (_db.select(_db.healthMetrics)..where(
                  (t) =>
                      t.id.equals(id) &
                      t.deletedAt.isNull() &
                      t.metricType.equals(kind.name),
                ))
                .getSingleOrNull();
        return r == null ? null : _metric(r);
      case HealthKind.sleep:
        final r =
            await (_db.select(_db.sleepRecords)
                  ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
                .getSingleOrNull();
        return r == null ? null : _sleep(r);
      case HealthKind.exercise:
        final r =
            await (_db.select(_db.exerciseRecords)
                  ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
                .getSingleOrNull();
        return r == null ? null : _exercise(r);
    }
  }

  @override
  Future<HealthRecord> add(HealthRecord record) async {
    final id = newId();
    switch (record) {
      case BpRecord():
        await _db
            .into(_db.bpRecords)
            .insert(
              BpRecordsCompanion.insert(
                id: Value(id),
                systolic: record.systolic,
                diastolic: record.diastolic,
                pulse: Value(record.pulse),
                recordedAt: record.recordedAt,
                note: Value(record.note),
              ),
            );
      case GlucoseRecord():
        await _db
            .into(_db.glucoseRecords)
            .insert(
              GlucoseRecordsCompanion.insert(
                id: Value(id),
                valueX100: record.valueX100,
                unit: record.unit,
                context: record.context,
                recordedAt: record.recordedAt,
                note: Value(record.note),
              ),
            );
      case MetricRecord():
        await _db
            .into(_db.healthMetrics)
            .insert(
              HealthMetricsCompanion.insert(
                id: Value(id),
                metricType: record.metric,
                valueX100: record.valueX100,
                recordedAt: record.recordedAt,
                note: Value(record.note),
              ),
            );
      case SleepRecord():
        await _db
            .into(_db.sleepRecords)
            .insert(
              SleepRecordsCompanion.insert(
                id: Value(id),
                startAt: record.startAt,
                endAt: record.endAt,
                quality: Value(record.quality),
                note: Value(record.note),
              ),
            );
      case ExerciseRecord():
        await _db
            .into(_db.exerciseRecords)
            .insert(
              ExerciseRecordsCompanion.insert(
                id: Value(id),
                activity: record.activity,
                durationMin: record.minutes,
                intensity: record.intensity,
                distanceX100: Value(record.distanceX100),
                caloriesKcal: Value(record.caloriesGiven),
                recordedAt: record.recordedAt,
                note: Value(record.note),
              ),
            );
    }
    return (await byId(record.kind, id))!;
  }

  DateTime get _now => DateTime.now().toUtc();

  @override
  Future<void> update(HealthRecord record) async {
    switch (record) {
      case BpRecord():
        await (_db.update(
          _db.bpRecords,
        )..where((t) => t.id.equals(record.id))).write(
          BpRecordsCompanion(
            systolic: Value(record.systolic),
            diastolic: Value(record.diastolic),
            pulse: Value(record.pulse),
            recordedAt: Value(record.recordedAt),
            note: Value(record.note),
            updatedAt: Value(_now),
          ),
        );
      case GlucoseRecord():
        await (_db.update(
          _db.glucoseRecords,
        )..where((t) => t.id.equals(record.id))).write(
          GlucoseRecordsCompanion(
            valueX100: Value(record.valueX100),
            unit: Value(record.unit),
            context: Value(record.context),
            recordedAt: Value(record.recordedAt),
            note: Value(record.note),
            updatedAt: Value(_now),
          ),
        );
      case MetricRecord():
        await (_db.update(
          _db.healthMetrics,
        )..where((t) => t.id.equals(record.id))).write(
          HealthMetricsCompanion(
            valueX100: Value(record.valueX100),
            recordedAt: Value(record.recordedAt),
            note: Value(record.note),
            updatedAt: Value(_now),
          ),
        );
      case SleepRecord():
        await (_db.update(
          _db.sleepRecords,
        )..where((t) => t.id.equals(record.id))).write(
          SleepRecordsCompanion(
            startAt: Value(record.startAt),
            endAt: Value(record.endAt),
            quality: Value(record.quality),
            note: Value(record.note),
            updatedAt: Value(_now),
          ),
        );
      case ExerciseRecord():
        await (_db.update(
          _db.exerciseRecords,
        )..where((t) => t.id.equals(record.id))).write(
          ExerciseRecordsCompanion(
            activity: Value(record.activity),
            durationMin: Value(record.minutes),
            intensity: Value(record.intensity),
            distanceX100: Value(record.distanceX100),
            caloriesKcal: Value(record.caloriesGiven),
            recordedAt: Value(record.recordedAt),
            note: Value(record.note),
            updatedAt: Value(_now),
          ),
        );
    }
  }

  @override
  Future<void> delete(HealthKind kind, String id) async {
    final now = Value<DateTime?>(_now);
    switch (kind) {
      case HealthKind.bp:
        await (_db.update(_db.bpRecords)..where((t) => t.id.equals(id))).write(
          BpRecordsCompanion(deletedAt: now, updatedAt: Value(_now)),
        );
      case HealthKind.glucose:
        await (_db.update(
          _db.glucoseRecords,
        )..where((t) => t.id.equals(id))).write(
          GlucoseRecordsCompanion(deletedAt: now, updatedAt: Value(_now)),
        );
      case HealthKind.weight:
      case HealthKind.height:
      case HealthKind.heartRate:
        await (_db.update(
          _db.healthMetrics,
        )..where((t) => t.id.equals(id))).write(
          HealthMetricsCompanion(deletedAt: now, updatedAt: Value(_now)),
        );
      case HealthKind.sleep:
        await (_db.update(
          _db.sleepRecords,
        )..where((t) => t.id.equals(id))).write(
          SleepRecordsCompanion(deletedAt: now, updatedAt: Value(_now)),
        );
      case HealthKind.exercise:
        await (_db.update(
          _db.exerciseRecords,
        )..where((t) => t.id.equals(id))).write(
          ExerciseRecordsCompanion(deletedAt: now, updatedAt: Value(_now)),
        );
    }
  }
}
