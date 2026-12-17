import 'dart:async';

import 'package:get/get.dart';

import '../../features/ai/ask/domain/ask_parser.dart';
import '../../features/ai/ask/presentation/ask_service.dart';
import '../../features/ai/chat/presentation/chat_controller.dart';
import '../../features/ai/guardrails/domain/guardrail_pipeline.dart';
import '../../features/ai/quickadd/domain/quick_lexicon.dart';
import '../../features/ai/quickadd/presentation/quick_add_controller.dart';
import '../../features/documents/domain/document_use_cases.dart';
import '../../features/finance/domain/budget_use_cases.dart';
import '../../features/goals/domain/goal_use_cases.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/steps/domain/step_log.dart';
import '../../features/steps/presentation/steps_controller.dart';
import '../../features/health/domain/medicine_use_cases.dart';
import '../../features/finance/domain/finance_use_cases.dart';
import '../../features/finance/domain/transaction_use_cases.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/health/domain/health_use_cases.dart';
import '../../features/time/domain/time_use_cases.dart';
import 'quick_add_binding.dart';

ChatController makeChatController() => ChatController(
  pipeline: Get.find<GuardrailPipeline>(),
  lexicon: Get.find<QuickLexicon>(),
  startAdd: Get.isRegistered<QuickAddController>()
      ? (message) => unawaited(Get.find<QuickAddController>().submit(message))
      : null,
  ask: Get.isRegistered<AskParser>()
      ? AskService(
          parser: Get.find<AskParser>(),
          watchAccounts: Get.find<WatchAccounts>(),
          watchCategories: Get.find<WatchCategories>(),
          watchActivities: Get.find<WatchActivityCategories>(),
          watchTransactions: Get.find<WatchTransactions>(),
          context: Get.find<UserContext>(),
          watchTimeEntries: Get.isRegistered<WatchTimeEntries>()
              ? Get.find<WatchTimeEntries>()
              : null,
          watchHealth: Get.isRegistered<WatchHealthRecords>()
              ? Get.find<WatchHealthRecords>()
              : null,
          watchBudgets: Get.isRegistered<WatchBudgets>()
              ? Get.find<WatchBudgets>()
              : null,
          readSteps: Get.isRegistered<SettingsRepository>()
              ? () async => StepLog.fromJson(
                  await Get.find<SettingsRepository>().get(StepsController.key),
                )
              : null,
          watchMedicines: Get.isRegistered<WatchMedicines>()
              ? Get.find<WatchMedicines>()
              : null,
          watchDoseLogs: Get.isRegistered<WatchDoseLogs>()
              ? Get.find<WatchDoseLogs>()
              : null,
          watchGoals: Get.isRegistered<WatchGoals>()
              ? Get.find<WatchGoals>()
              : null,
          searchDocuments: Get.isRegistered<SearchDocuments>()
              ? Get.find<SearchDocuments>()
              : null,
        )
      : null,
);

/// Chat and Add together.
class AssistantBinding extends Bindings {
  @override
  void dependencies() {
    QuickAddBinding().dependencies();
    Get.lazyPut<ChatController>(makeChatController);
  }
}
