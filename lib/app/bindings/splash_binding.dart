import 'package:get/get.dart';

import '../splash/splash_controller.dart';
import '../startup/app_startup.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SplashController>(
      () => SplashController(startup: Get.find<AppStartup>()),
    );
  }
}
