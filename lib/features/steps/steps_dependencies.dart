import 'package:get/get.dart';

import 'data/platform_step_source.dart';
import 'domain/step_source.dart';

void registerStepsDependencies() {
  if (Get.isRegistered<StepSource>()) return;
  Get.put<StepSource>(PlatformStepSource(), permanent: true);
}
