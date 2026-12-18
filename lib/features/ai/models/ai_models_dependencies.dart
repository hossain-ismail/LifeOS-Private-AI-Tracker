import 'dart:io';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/device/device_profile_source.dart';
import '../../../core/device/network_source.dart';
import 'data/http_model_downloader.dart';
import 'data/llamadart_engine.dart';
import 'data/local_model_store.dart';
import 'domain/llm_engine.dart';
import 'domain/model_catalog.dart';
import 'domain/model_download.dart';
import 'domain/model_store.dart';

/// Creates the AI model objects. Safe to call again. The engine is only
/// created here; no model is loaded until the user picks one.
Future<void> registerAiModelDependencies({
  Directory? modelsDirectory,
  AssetBundle? bundle,
}) async {
  if (Get.isRegistered<ModelCatalog>()) return;
  final source = bundle ?? rootBundle;
  final catalog = ModelCatalog.parse(
    await source.loadString('assets/models/model_catalog.json'),
  );
  final directory =
      modelsDirectory ??
      Directory('${(await getApplicationSupportDirectory()).path}/models');
  Get.put<ModelCatalog>(catalog, permanent: true);
  Get.put<ModelStore>(LocalModelStore(directory), permanent: true);
  Get.put<ModelDownloader>(
    HttpModelDownloader(directory: directory),
    permanent: true,
  );
  Get.put<DeviceProfileSource>(PlatformDeviceProfileSource(), permanent: true);
  Get.put<NetworkSource>(PlatformNetworkSource(), permanent: true);
  Get.put<LlmEngine>(LlamaDartEngine(), permanent: true);
}
