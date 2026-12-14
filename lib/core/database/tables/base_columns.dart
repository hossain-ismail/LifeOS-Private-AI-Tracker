import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../converters/utc_iso_converter.dart';

const _uuid = Uuid();

/// A new UUID v4. Public because Drift's generated code calls it.
String newUuid() => _uuid.v4();

/// Same as [newUuid], for code outside the generated files.
String newId() => newUuid();

/// The current time as a UTC ISO-8601 string. Public for the same reason.
String nowUtcIso() => const UtcIsoConverter().toSql(DateTime.now());

/// Columns every LifeOS table has.
///
/// - [id]: UUID v4 text, so backups and future sync never collide.
/// - [createdAt] / [updatedAt]: UTC ISO-8601 text. [updatedAt] must be set by
///   the code that updates a row (there is no database trigger).
/// - [deletedAt]: null while the row is alive; set to the deletion time for a
///   soft delete. Every query must filter `deleted_at IS NULL`.
mixin BaseColumns on Table {
  TextColumn get id => text().clientDefault(newUuid)();

  TextColumn get createdAt =>
      text().clientDefault(nowUtcIso).map(const UtcIsoConverter())();

  TextColumn get updatedAt =>
      text().clientDefault(nowUtcIso).map(const UtcIsoConverter())();

  TextColumn get deletedAt => text().map(const UtcIsoConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
