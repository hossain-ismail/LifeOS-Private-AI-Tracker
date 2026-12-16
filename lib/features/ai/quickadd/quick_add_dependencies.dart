import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../settings/domain/settings_repository.dart';
import '../guardrails/data/guardrail_asset_loader.dart';
import '../guardrails/domain/guardrail_pipeline.dart';
import '../models/domain/llm_engine.dart';
import '../models/domain/model_catalog.dart';
import '../models/domain/model_session.dart';
import '../models/domain/model_store.dart';
import '../ask/domain/ask_parser.dart';
import 'domain/quick_add_service.dart';
import 'domain/quick_lexicon.dart';

/// Creates the Quick add objects. Needs the AI model objects first. Safe to
/// call again.
Future<void> registerQuickAddDependencies({AssetBundle? bundle}) async {
  if (Get.isRegistered<QuickAddService>()) return;
  final source = bundle ?? rootBundle;
  final guardrails = await GuardrailAssetLoader(bundle: bundle).load();
  final lexicon = QuickLexicon.parse(
    await source.loadString('assets/quickadd/lexicon.json'),
  );
  final engine = Get.find<LlmEngine>();
  final session = ModelSession(
    catalog: Get.find<ModelCatalog>(),
    store: Get.find<ModelStore>(),
    engine: engine,
    settings: Get.find<SettingsRepository>(),
  );
  Get.put<AskParser>(
    AskParser(
      AskLexicon.parse(await source.loadString('assets/ask/lexicon.json')),
    ),
    permanent: true,
  );
  Get.put<GuardrailPipeline>(GuardrailPipeline(guardrails), permanent: true);
  Get.put<QuickLexicon>(lexicon, permanent: true);
  Get.put<QuickAddService>(
    QuickAddService(
      lexicon: lexicon,
      engine: engine,
      ensureModel: session.ensureLoaded,
    ),
    permanent: true,
  );
}
