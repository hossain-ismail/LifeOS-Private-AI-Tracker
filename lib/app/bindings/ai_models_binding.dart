import 'package:get/get.dart';

import '../../core/device/device_profile_source.dart';
import '../../core/device/network_source.dart';
import '../../features/ai/models/domain/llm_engine.dart';
import '../../features/ai/models/domain/model_catalog.dart';
import '../../features/ai/models/domain/model_download.dart';
import '../../features/ai/models/domain/model_store.dart';
import '../../features/ai/models/presentation/ai_setup_controller.dart';
import '../../features/ai/models/presentation/model_manager_controller.dart';
import '../../features/settings/domain/settings_repository.dart';

ModelManagerController makeModelManagerController() => ModelManagerController(
  catalog: Get.find<ModelCatalog>(),
  store: Get.find<ModelStore>(),
  downloader: Get.find<ModelDownloader>(),
  deviceSource: Get.find<DeviceProfileSource>(),
  engine: Get.find<LlmEngine>(),
  settings: Get.find<SettingsRepository>(),
);

class AiModelsBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<ModelManagerController>()) return;
    Get.lazyPut<ModelManagerController>(makeModelManagerController);
  }
}

/// Creates the model manager and the first-run setup for the whole app (they
/// outlive any screen, because a download carries on while the user moves
/// around). Safe to call again.
void registerAiSetup() {
  if (Get.isRegistered<AiSetupController>()) return;
  if (!Get.isRegistered<ModelManagerController>()) {
    Get.put<ModelManagerController>(
      makeModelManagerController(),
      permanent: true,
    );
  }
  Get.put<AiSetupController>(
    AiSetupController(
      manager: Get.find<ModelManagerController>(),
      settings: Get.find<SettingsRepository>(),
      network: Get.find<NetworkSource>(),
    ),
    permanent: true,
  );
}
