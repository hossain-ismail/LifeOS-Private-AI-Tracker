import 'package:get/get.dart';

import '../../features/profile/domain/app_language.dart';
import '../../features/profile/domain/profile_use_cases.dart';
import '../../features/profile/domain/timezone_service.dart';
import '../../features/profile/presentation/profile_setup_controller.dart';

class ProfileSetupBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<ProfileSetupController>()) return;
    Get.lazyPut<ProfileSetupController>(
      () => ProfileSetupController(
        saveUserProfile: Get.find<SaveUserProfile>(),
        timezones: Get.find<TimezoneService>(),
        // Start in the language the app is already showing.
        initialLanguage: AppLanguage.fromDeviceCode(Get.locale?.languageCode),
      ),
    );
  }
}
