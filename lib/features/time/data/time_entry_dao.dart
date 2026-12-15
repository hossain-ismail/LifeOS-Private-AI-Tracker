import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'time_entries_table.dart';

part 'time_entry_dao.g.dart';

@DriftAccessor(tables: [TimeEntries])
class TimeEntryDao extends DatabaseAccessor<AppDatabase>
    with _$TimeEntryDaoMixin {
  TimeEntryDao(super.attachedDatabase);

  /// Days are `YYYY-MM-DD` text, so comparing the text compares the dates.
  SimpleSelectStatement<$TimeEntriesTable, TimeEntryRow> _between(
    String from,
    String to,
  ) => select(timeEntries)
    ..where(
      (e) =>
          e.deletedAt.isNull() &
          e.entryDate.isBiggerOrEqualValue(from) &
          e.entryDate.isSmallerOrEqualValue(to),
    )
    ..orderBy([
      (e) => OrderingTerm.desc(e.entryDate),
      (e) => OrderingTerm.desc(e.createdAt),
    ]);

  Stream<List<TimeEntryRow>> watchRange(String from, String to) =>
      _between(from, to).watch();

  Future<List<TimeEntryRow>> range(String from, String to) =>
      _between(from, to).get();

  Future<TimeEntryRow?> byId(String id) =>
      (select(timeEntries)
            ..where((e) => e.id.equals(id) & e.deletedAt.isNull()))
          .getSingleOrNull();

  Future<void> insertRow(TimeEntriesCompanion row) =>
      into(timeEntries).insert(row);

  Future<void> updateRow(String id, TimeEntriesCompanion changes) =>
      (update(timeEntries)..where((e) => e.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );

  Future<void> softDelete(String id) =>
      (update(timeEntries)..where((e) => e.id.equals(id))).write(
        TimeEntriesCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

  /// Topics used before, most recent first, each once (capitals ignored).
  /// The text is a bound value; nothing typed is spliced into the query.
  Stream<List<String>> watchTopics(int limit) => customSelect(
    "SELECT topic, MAX(created_at) AS last FROM time_entries "
    "WHERE deleted_at IS NULL AND topic != '' "
    'GROUP BY LOWER(topic) ORDER BY last DESC LIMIT ?',
    variables: [Variable<int>(limit)],
    readsFrom: {timeEntries},
  ).watch().map((rows) => [for (final r in rows) r.read<String>('topic')]);
}
