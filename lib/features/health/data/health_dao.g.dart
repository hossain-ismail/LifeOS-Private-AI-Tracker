// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_dao.dart';

// ignore_for_file: type=lint
mixin _$HealthDaoMixin on DatabaseAccessor<AppDatabase> {
  $BpRecordsTable get bpRecords => attachedDatabase.bpRecords;
  $GlucoseRecordsTable get glucoseRecords => attachedDatabase.glucoseRecords;
  $HealthMetricsTable get healthMetrics => attachedDatabase.healthMetrics;
  $SleepRecordsTable get sleepRecords => attachedDatabase.sleepRecords;
  $ExerciseRecordsTable get exerciseRecords => attachedDatabase.exerciseRecords;
  HealthDaoManager get managers => HealthDaoManager(this);
}

class HealthDaoManager {
  final _$HealthDaoMixin _db;
  HealthDaoManager(this._db);
  $$BpRecordsTableTableManager get bpRecords =>
      $$BpRecordsTableTableManager(_db.attachedDatabase, _db.bpRecords);
  $$GlucoseRecordsTableTableManager get glucoseRecords =>
      $$GlucoseRecordsTableTableManager(
        _db.attachedDatabase,
        _db.glucoseRecords,
      );
  $$HealthMetricsTableTableManager get healthMetrics =>
      $$HealthMetricsTableTableManager(_db.attachedDatabase, _db.healthMetrics);
  $$SleepRecordsTableTableManager get sleepRecords =>
      $$SleepRecordsTableTableManager(_db.attachedDatabase, _db.sleepRecords);
  $$ExerciseRecordsTableTableManager get exerciseRecords =>
      $$ExerciseRecordsTableTableManager(
        _db.attachedDatabase,
        _db.exerciseRecords,
      );
}
