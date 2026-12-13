import 'package:drift/drift.dart';

import 'converters/utc_iso_converter.dart';
import 'tables/app_settings.dart';
import 'tables/base_columns.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Drift opens the file lazily, on the first query. Call this at startup so
  /// a wrong key or missing encryption fails immediately, not at first use.
  Future<void> ensureOpen() => doWhenOpened((_) {});

  /// Bump this and add a step in [migration] whenever a table changes.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Future schema versions add their migration steps here.
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
