import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/app_module.dart';
import 'user_profiles_table.dart';

part 'user_profile_dao.g.dart';

/// Database access for the profile. It knows rows, not the domain entity.
@DriftAccessor(tables: [UserProfiles])
class UserProfileDao extends DatabaseAccessor<AppDatabase>
    with _$UserProfileDaoMixin {
  UserProfileDao(super.attachedDatabase);

  // Soft-deleted rows (deleted_at set) are never returned.
  SimpleSelectStatement<$UserProfilesTable, UserProfileRow> get _active =>
      select(userProfiles)
        ..where((row) => row.deletedAt.isNull())
        ..orderBy([(row) => OrderingTerm.asc(row.createdAt)])
        ..limit(1);

  Future<UserProfileRow?> findActive() => _active.getSingleOrNull();

  Stream<UserProfileRow?> watchActive() => _active.watchSingleOrNull();

  /// Updates the profile if there is one, otherwise creates it.
  ///
  /// Check-then-write runs in one transaction. Drift runs transactions one
  /// after another, so two saves at the same moment cannot both decide
  /// "there is none yet" and create two rows.
  Future<void> upsert({
    required String? name,
    required String currencyCode,
    required String timezoneId,
    required String languageCode,
    required Set<AppModule> enabledModules,
  }) {
    return transaction(() async {
      final existing = await findActive();
      if (existing == null) {
        await into(userProfiles).insert(
          UserProfilesCompanion.insert(
            name: Value(name),
            currencyCode: currencyCode,
            timezoneId: timezoneId,
            languageCode: languageCode,
            enabledModules: enabledModules,
          ),
        );
      } else {
        await (update(
          userProfiles,
        )..where((row) => row.id.equals(existing.id))).write(
          UserProfilesCompanion(
            name: Value(name),
            currencyCode: Value(currencyCode),
            timezoneId: Value(timezoneId),
            languageCode: Value(languageCode),
            enabledModules: Value(enabledModules),
            // Nothing updates this automatically: whoever writes sets it.
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
      }
    });
  }
}
