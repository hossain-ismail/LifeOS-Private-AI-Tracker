import 'package:get/get.dart';

import '../../features/profile/domain/app_language.dart';

/// The language the app is showing right now (English if unsure).
AppLanguage currentLanguage() =>
    AppLanguage.fromDeviceCode(Get.locale?.languageCode);
