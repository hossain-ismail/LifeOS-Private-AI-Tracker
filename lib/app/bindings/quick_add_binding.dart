import 'package:get/get.dart';

import '../../features/ai/ask/domain/ask_parser.dart';
import '../../features/ai/voice/domain/speech_engine.dart';
import '../../features/ai/voice/presentation/voice_controller.dart';
import '../../features/profile/domain/app_language.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../shared/format/current_language.dart';
import '../../features/documents/domain/document_use_cases.dart';
import '../../features/ai/guardrails/domain/guardrail_pipeline.dart';
import '../../features/ai/models/domain/llm_engine.dart';
import '../../features/ai/quickadd/domain/quick_add_saver.dart';
import '../../features/ai/quickadd/domain/quick_add_service.dart';
import '../../features/ai/quickadd/domain/quick_lexicon.dart';
import '../../features/ai/quickadd/presentation/quick_add_controller.dart';
import '../../features/finance/domain/budget_use_cases.dart';
import '../../features/finance/domain/finance_use_cases.dart';
import '../../features/finance/domain/transaction_use_cases.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/health/domain/health_use_cases.dart';
import '../../features/health/domain/medicine_use_cases.dart';
import '../../features/time/domain/time_use_cases.dart';

QuickAddController makeQuickAddController() => QuickAddController(
  pipeline: Get.find<GuardrailPipeline>(),
  service: Get.find<QuickAddService>(),
  lexicon: Get.find<QuickLexicon>(),
  engine: Get.find<LlmEngine>(),
  watchAccounts: Get.find<WatchAccounts>(),
  watchCategories: Get.find<WatchCategories>(),
  watchActivities: Get.find<WatchActivityCategories>(),
  watchMedicines: Get.find<WatchMedicines>(),
  watchTransactions: Get.find<WatchTransactions>(),
  saver: QuickAddSaver(
    addTransaction: Get.find<AddTransaction>(),
    addTransfer: Get.find<AddTransfer>(),
    addTimeEntry: Get.find<AddTimeEntry>(),
    addHealthRecord: Get.find<AddHealthRecord>(),
    answerDose: Get.find<AnswerDose>(),
  ),
  context: Get.find<UserContext>(),
  askParser: Get.isRegistered<AskParser>() ? Get.find<AskParser>() : null,
  watchTimeEntries: Get.isRegistered<WatchTimeEntries>()
      ? Get.find<WatchTimeEntries>()
      : null,
  watchBudgets: Get.isRegistered<WatchBudgets>()
      ? Get.find<WatchBudgets>()
      : null,
  searchDocuments: Get.isRegistered<SearchDocuments>()
      ? Get.find<SearchDocuments>()
      : null,
  watchHealth: Get.isRegistered<WatchHealthRecords>()
      ? Get.find<WatchHealthRecords>()
      : null,
);

class QuickAddBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<QuickAddController>()) return;
    Get.lazyPut<QuickAddController>(makeQuickAddController);
    if (Get.isRegistered<SpeechEngine>() &&
        !Get.isRegistered<VoiceController>()) {
      Get.lazyPut<VoiceController>(
        () => VoiceController(
          engine: Get.find<SpeechEngine>(),
          settings: Get.find<SettingsRepository>(),
          initialLanguage: currentLanguage() == AppLanguage.bengali
              ? 'bn'
              : 'en',
        ),
      );
    }
  }
}
