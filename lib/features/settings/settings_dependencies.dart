import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/change_currency_impl.dart';
import 'data/settings_repository_impl.dart';
import 'domain/change_currency.dart';
import 'domain/settings_repository.dart';
import 'domain/week_start.dart';
import 'theme_setting.dart';

/// Creates the settings objects once the database is open. Safe to call again.
void registerSettingsDependencies(AppDatabase database) {
  if (Get.isRegistered<SettingsRepository>()) return;
  final repository = SettingsRepositoryImpl(database.appSettingsDao);
  Get.put<SettingsRepository>(repository, permanent: true);
  Get.put(WatchWeekStart(repository), permanent: true);
  Get.put(SetWeekStart(repository), permanent: true);
  Get.put<ChangeCurrency>(ChangeCurrencyImpl(database), permanent: true);
  Get.put(ThemeSetting(repository), permanent: true);
}
