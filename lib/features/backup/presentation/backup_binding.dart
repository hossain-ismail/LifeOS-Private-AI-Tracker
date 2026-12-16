import 'package:get/get.dart';

import '../../settings/domain/settings_repository.dart';
import '../backup_dependencies.dart';
import '../domain/backup_files.dart';
import '../domain/backup_service.dart';
import 'backup_controller.dart';

class BackupBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => BackupController(
        service: Get.find<BackupService>(),
        files: Get.find<BackupFiles>(),
        settings: Get.find<SettingsRepository>(),
        beforeRestore: pauseForRestore,
        afterRestore: resumeAfterRestore,
      ),
    );
  }
}
