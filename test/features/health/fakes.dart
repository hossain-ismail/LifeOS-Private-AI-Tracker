import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_repository.dart';

HealthRecord _withId(HealthRecord r, String id) => switch (r) {
  BpRecord() => BpRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    systolic: r.systolic,
    diastolic: r.diastolic,
    pulse: r.pulse,
  ),
  GlucoseRecord() => GlucoseRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    valueX100: r.valueX100,
    unit: r.unit,
    context: r.context,
  ),
  MetricRecord() => MetricRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    metric: r.metric,
    valueX100: r.valueX100,
  ),
  SleepRecord() => SleepRecord(
    id: id,
    note: r.note,
    startAt: r.startAt,
    endAt: r.endAt,
    quality: r.quality,
  ),
  ExerciseRecord() => ExerciseRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    activity: r.activity,
    minutes: r.minutes,
    intensity: r.intensity,
    distanceX100: r.distanceX100,
    caloriesGiven: r.caloriesGiven,
  ),
};

/// Health records kept in memory.
class FakeHealthRepository implements HealthRepository {
  FakeHealthRepository([List<HealthRecord>? start]) : _items = [...?start];

  /// A realistic month around 13 December 2026, 16:00 in Dhaka (10:00 UTC):
  /// today a BP reading, a weight, a walk and last night's sleep; yesterday
  /// a glucose reading; earlier a height, a heart rate and an older weight.
  factory FakeHealthRepository.sample() {
    final now = DateTime.utc(2026, 12, 13, 10);
    DateTime ago(Duration d) => now.subtract(d);
    return FakeHealthRepository([
      BpRecord(
        id: 'bp1',
        recordedAt: ago(const Duration(hours: 1)),
        note: null,
        systolic: 120,
        diastolic: 80,
        pulse: 72,
      ),
      MetricRecord(
        id: 'w1',
        recordedAt: ago(const Duration(hours: 3)),
        note: null,
        metric: HealthKind.weight,
        valueX100: 7250,
      ),
      ExerciseRecord(
        id: 'ex1',
        recordedAt: ago(const Duration(hours: 4)),
        note: null,
        activity: Activity.walking,
        minutes: 60,
        intensity: Intensity.moderate,
      ),
      SleepRecord(
        id: 's1',
        note: null,
        // Slept 23:30 to 07:00 in Dhaka (7h 30m), waking this morning.
        startAt: ago(const Duration(hours: 16, minutes: 30)),
        endAt: ago(const Duration(hours: 9)),
        quality: 4,
      ),
      GlucoseRecord(
        id: 'g1',
        recordedAt: ago(const Duration(days: 1, hours: 2)),
        note: null,
        valueX100: 9500,
        unit: GlucoseUnit.mgdl,
        context: GlucoseContext.fasting,
      ),
      MetricRecord(
        id: 'h1',
        recordedAt: ago(const Duration(days: 9)),
        note: null,
        metric: HealthKind.height,
        valueX100: 17500,
      ),
      MetricRecord(
        id: 'hr1',
        recordedAt: ago(const Duration(days: 5)),
        note: null,
        metric: HealthKind.heartRate,
        valueX100: 6800,
      ),
      MetricRecord(
        id: 'w0',
        recordedAt: ago(const Duration(days: 12)),
        note: null,
        metric: HealthKind.weight,
        valueX100: 7400,
      ),
    ]);
  }

  final List<HealthRecord> _items;
  final _changes = StreamController<void>.broadcast();

  bool failWrites = false;

  List<HealthRecord> get items => List.unmodifiable(_items);

  List<HealthRecord> _range(DateTime from, DateTime to) =>
      [
        for (final r in _items)
          if (!r.recordedAt.isBefore(from) && r.recordedAt.isBefore(to)) r,
      ]..sort((a, b) {
        final t = b.recordedAt.compareTo(a.recordedAt);
        return t != 0 ? t : a.id.compareTo(b.id);
      });

  Map<HealthKind, HealthRecord> _latest() {
    final out = <HealthKind, HealthRecord>{};
    for (final r in _items) {
      final cur = out[r.kind];
      if (cur == null || r.recordedAt.isAfter(cur.recordedAt)) out[r.kind] = r;
    }
    return out;
  }

  @override
  Stream<List<HealthRecord>> watchRange(DateTime from, DateTime to) async* {
    yield _range(from, to);
    await for (final _ in _changes.stream) {
      yield _range(from, to);
    }
  }

  @override
  Stream<Map<HealthKind, HealthRecord>> watchLatest() async* {
    yield _latest();
    await for (final _ in _changes.stream) {
      yield _latest();
    }
  }

  @override
  Future<HealthRecord?> byId(HealthKind kind, String id) async {
    for (final r in _items) {
      if (r.kind == kind && r.id == id) return r;
    }
    return null;
  }

  @override
  Future<HealthRecord> add(HealthRecord record) async {
    if (failWrites) throw StateError('database busy');
    final saved = _withId(record, newId());
    _items.add(saved);
    _changes.add(null);
    return saved;
  }

  @override
  Future<void> update(HealthRecord record) async {
    if (failWrites) throw StateError('database busy');
    final i = _items.indexWhere((r) => r.id == record.id);
    _items[i] = record;
    _changes.add(null);
  }

  @override
  Future<void> delete(HealthKind kind, String id) async {
    _items.removeWhere((r) => r.id == id && r.kind == kind);
    _changes.add(null);
  }
}
