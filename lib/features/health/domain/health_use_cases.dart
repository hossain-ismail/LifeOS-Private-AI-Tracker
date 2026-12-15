import 'health_record.dart';
import 'health_repository.dart';
import 'health_rules.dart';

class WatchHealthRecords {
  const WatchHealthRecords(this._repository);
  final HealthRepository _repository;

  Stream<List<HealthRecord>> call(DateTime fromUtc, DateTime toUtc) =>
      _repository.watchRange(fromUtc, toUtc);
}

class WatchLatestHealth {
  const WatchLatestHealth(this._repository);
  final HealthRepository _repository;

  Stream<Map<HealthKind, HealthRecord>> call() => _repository.watchLatest();
}

HealthRecord _tidy(HealthRecord r) {
  String? note(String? n) {
    final t = n?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  return switch (r) {
    BpRecord() => BpRecord(
      id: r.id,
      recordedAt: r.recordedAt,
      note: note(r.note),
      systolic: r.systolic,
      diastolic: r.diastolic,
      pulse: r.pulse,
    ),
    GlucoseRecord() => GlucoseRecord(
      id: r.id,
      recordedAt: r.recordedAt,
      note: note(r.note),
      valueX100: r.valueX100,
      unit: r.unit,
      context: r.context,
    ),
    MetricRecord() => MetricRecord(
      id: r.id,
      recordedAt: r.recordedAt,
      note: note(r.note),
      metric: r.metric,
      valueX100: r.valueX100,
    ),
    SleepRecord() => SleepRecord(
      id: r.id,
      note: note(r.note),
      startAt: r.startAt,
      endAt: r.endAt,
      quality: r.quality,
    ),
    ExerciseRecord() => ExerciseRecord(
      id: r.id,
      recordedAt: r.recordedAt,
      note: note(r.note),
      activity: r.activity,
      minutes: r.minutes,
      intensity: r.intensity,
      distanceX100: r.distanceX100,
      caloriesGiven: r.caloriesGiven,
    ),
  };
}

class AddHealthRecord {
  const AddHealthRecord(this._repository, this._now);
  final HealthRepository _repository;
  final DateTime Function() _now;

  /// Throws [HealthException] when something is not believable.
  Future<HealthRecord> call(HealthRecord record) async {
    final problem = HealthRules.problem(record, _now());
    if (problem != null) throw HealthException(problem);
    return _repository.add(_tidy(record));
  }
}

class UpdateHealthRecord {
  const UpdateHealthRecord(this._repository, this._now);
  final HealthRepository _repository;
  final DateTime Function() _now;

  Future<void> call(HealthRecord record) async {
    final problem = HealthRules.problem(record, _now());
    if (problem != null) throw HealthException(problem);
    if (await _repository.byId(record.kind, record.id) == null) {
      throw const HealthException(HealthError.notFound);
    }
    await _repository.update(_tidy(record));
  }
}

class DeleteHealthRecord {
  const DeleteHealthRecord(this._repository);
  final HealthRepository _repository;

  Future<void> call(HealthKind kind, String id) => _repository.delete(kind, id);
}
