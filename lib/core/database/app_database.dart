import 'package:drift/drift.dart';

import '../../features/profile/data/app_module_set_converter.dart';
import '../../features/profile/domain/app_module.dart';
import '../../features/profile/data/user_profile_dao.dart';
import '../../features/profile/data/user_profiles_table.dart';
import 'converters/utc_iso_converter.dart';
import 'tables/app_settings.dart';
import 'tables/base_columns.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [AppSettings, UserProfiles], daos: [UserProfileDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Drift opens the file lazily, on the first query. Call this at startup so
  /// a wrong key or missing encryption fails immediately, not at first use.
  Future<void> ensureOpen() => doWhenOpened((_) {});

  /// Bump this and add a step in [migration] whenever a table changes.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 -> v2 (F02): the user profile. Existing tables are left alone.
      if (from < 2) {
        await m.createTable(userProfiles);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
