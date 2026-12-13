import 'package:drift/drift.dart';

/// Stores a [DateTime] as a UTC ISO-8601 string (e.g. 2026-12-14T09:30:00.000Z)
/// and always returns it as UTC. Screens convert to the user's timezone.
class UtcIsoConverter extends TypeConverter<DateTime, String> {
  const UtcIsoConverter();

  @override
  DateTime fromSql(String fromDb) => DateTime.parse(fromDb).toUtc();

  @override
  String toSql(DateTime value) => value.toUtc().toIso8601String();
}
