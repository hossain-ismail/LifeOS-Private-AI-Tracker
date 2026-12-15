import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/app_settings.dart';

part 'app_settings_dao.g.dart';

@DriftAccessor(tables: [AppSettings])
class AppSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$AppSettingsDaoMixin {
  AppSettingsDao(super.attachedDatabase);

  SimpleSelectStatement<$AppSettingsTable, AppSetting> _row(String key) =>
      select(appSettings)..where((s) => s.settingKey.equals(key));

  Future<String?> get(String key) async =>
      (await _row(key).getSingleOrNull())?.settingValue;

  Stream<String?> watch(String key) =>
      _row(key).watchSingleOrNull().map((r) => r?.settingValue);

  /// Updates the setting or creates it, in one transaction so two saves at the
  /// same moment cannot both create it.
  Future<void> set(String key, String value) => transaction(() async {
    final existing = await _row(key).getSingleOrNull();
    if (existing == null) {
      await into(appSettings).insert(
        AppSettingsCompanion.insert(settingKey: key, settingValue: value),
      );
    } else {
      await (update(appSettings)..where((s) => s.settingKey.equals(key))).write(
        AppSettingsCompanion(
          settingValue: Value(value),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
    }
  });
}
