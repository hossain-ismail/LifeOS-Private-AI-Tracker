import 'package:get/get.dart';

import '../../app/translations/app_translations.dart';
import '../../core/database/app_database.dart';
import '../profile/domain/profile_use_cases.dart';
import '../steps/presentation/steps_controller.dart';
import 'data/backup_store_impl.dart';
import 'data/picker_backup_files.dart';
import 'domain/backup_files.dart';
import 'domain/backup_service.dart';

/// Creates the backup objects once the database is open. Safe to call again.
void registerBackupDependencies(AppDatabase database) {
  if (Get.isRegistered<BackupService>()) return;
  Get.put(BackupService(BackupStoreImpl(database)), permanent: true);
  Get.put<BackupFiles>(PickerBackupFiles(), permanent: true);
}

/// Stops whatever might write old values over the restored ones.
Future<void> pauseForRestore() async {
  if (Get.isRegistered<StepsController>()) {
    await Get.find<StepsController>().suspend();
  }
}

/// Screens follow the database by themselves; these hold a copy of their own.
Future<void> resumeAfterRestore() async {
  if (Get.isRegistered<StepsController>()) {
    await Get.find<StepsController>().reload();
  }
  if (Get.isRegistered<GetUserProfile>()) {
    final profile = await Get.find<GetUserProfile>()();
    if (profile != null) await AppTranslations.apply(profile.language);
  }
}
