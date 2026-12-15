import 'health_record.dart';

abstract class HealthRepository {
  /// Records from [fromUtc] (included) to [toUtc] (excluded), newest first,
  /// all kinds together. Deleted ones never appear.
  Stream<List<HealthRecord>> watchRange(DateTime fromUtc, DateTime toUtc);

  /// The newest record of each kind there is.
  Stream<Map<HealthKind, HealthRecord>> watchLatest();

  Future<HealthRecord?> byId(HealthKind kind, String id);

  /// Saves a new record (its [HealthRecord.id] is ignored) and returns it.
  Future<HealthRecord> add(HealthRecord record);

  /// Saves the changes to the record with the same id and kind.
  Future<void> update(HealthRecord record);

  Future<void> delete(HealthKind kind, String id);
}
