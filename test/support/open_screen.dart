import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/startup/app_startup.dart';
import 'package:lifeos/core/device/device_profile_source.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';
import 'package:lifeos/features/ai/voice/domain/speech_engine.dart';
import 'package:lifeos/features/steps/domain/step_source.dart';
import 'package:lifeos/features/settings/domain/change_currency.dart';
import 'package:lifeos/features/settings/theme_setting.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_data.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';
import 'package:lifeos/features/ai/models/domain/llm_engine.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/domain/model_download.dart';
import 'package:lifeos/features/ai/models/domain/model_store.dart';
import 'package:lifeos/features/finance/domain/budget_repository.dart';
import 'package:lifeos/features/finance/domain/budget_use_cases.dart';
import 'package:lifeos/features/finance/domain/finance_repositories.dart';
import 'package:lifeos/features/finance/domain/finance_use_cases.dart';
import 'package:lifeos/features/finance/domain/transaction_repository.dart';
import 'package:lifeos/features/finance/domain/transaction_use_cases.dart';
import 'package:lifeos/features/finance/presentation/user_context.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/settings/domain/settings_repository.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';
import 'package:lifeos/features/goals/domain/goal_repository.dart';
import 'package:lifeos/features/documents/domain/document_query.dart';
import 'package:lifeos/features/documents/domain/document_repository.dart';
import 'package:lifeos/features/documents/domain/document_use_cases.dart';
import 'package:lifeos/features/goals/domain/goal_use_cases.dart';
import 'package:lifeos/features/health/domain/health_repository.dart';
import 'package:lifeos/features/health/domain/meal_repository.dart';
import 'package:lifeos/features/health/domain/medicine_repository.dart';
import 'package:lifeos/features/health/domain/medicine_use_cases.dart';
import 'package:lifeos/features/health/domain/reminder_sync.dart';
import 'package:lifeos/features/health/domain/reminders.dart';
import 'package:lifeos/features/health/domain/meal_use_cases.dart';
import 'package:lifeos/features/health/domain/health_use_cases.dart';
import 'package:lifeos/features/time/domain/learning_goal.dart';
import 'package:lifeos/features/time/domain/time_repository.dart';
import 'package:lifeos/features/time/domain/time_use_cases.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../features/ai/models/fakes.dart';
import '../features/finance/fakes.dart';
import '../features/ai/voice/fakes.dart';
import '../features/documents/fakes.dart';
import '../features/goals/fakes.dart';
import '../features/health/fakes.dart';
import '../features/time/fakes.dart';
import '../features/profile/fakes.dart';
import '../app/splash/fake_startup.dart';

/// The "current moment" in screen tests: 13 December 2026, 16:00 in Dhaka.
final DateTime testNow = DateTime.utc(2026, 12, 13, 10);

/// Phone and tablet sizes every screen is tested at, in logical pixels.
const Map<String, Size> testScreenSizes = {
  'small phone 320x568': Size(320, 568),
  'phone 360x640': Size(360, 640),
  'large phone 411x914': Size(411, 914),
  '7-inch tablet 600x960': Size(600, 960),
  '10-inch tablet 820x1180': Size(820, 1180),
  'phone sideways 914x411': Size(914, 411),
  'tablet sideways 1280x800': Size(1280, 800),
};

/// Opens the real app at [route] on a screen of [size], with the profile
/// objects the screens need backed by an in-memory repository. Returns that
/// repository so a test can look at what was saved.
Future<FakeProfileRepository> openScreen(
  WidgetTester tester,
  String route, {
  Size size = const Size(411, 914),
  double textScale = 1,
  Locale phoneLocale = const Locale('en', 'US'),
  Brightness brightness = Brightness.light,
  FakeProfileRepository? repository,
  AppStartup? startup,
  FakeAccountRepository? accounts,
  FakeCategoryRepository? categories,
  FakeTransactionRepository? transactions,
  FakeSettingsRepository? settings,
  FakeBudgetRepository? budgets,
  FakeTimeRepository? timeEntries,
  FakeActivityCategoryRepository? activityCategories,
  FakeHealthRepository? health,
  FakeMealRepository? meals,
  FakeMedicineRepository? medicines,
  FakeReminderScheduler? reminders,
  FakeGoalRepository? goals,
  FakeDocumentRepository? documents,
  AiModelFakes? aiModels,
  bool quickAdd = false,
  FakeSpeechEngine? voice,
  StepSource? steps,
  ChangeCurrency? changeCurrency,
}) async {
  const pixelRatio = 2.625;
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  tester.platformDispatcher.localeTestValue = phoneLocale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final repo = repository ?? FakeProfileRepository();
  final timezones = TimezoneServiceImpl();
  Get.put<TimezoneService>(timezones);
  Get.put<GetUserProfile>(GetUserProfile(repo));
  Get.put<WatchUserProfile>(WatchUserProfile(repo));
  Get.put<SaveUserProfile>(SaveUserProfile(repo, timezones));
  Get.put<AppStartup>(startup ?? FakeStartup(() async {}));

  // The finance objects, on in-memory repositories filled with realistic data.
  final accountRepo = accounts ?? FakeAccountRepository.sample();
  final categoryRepo = categories ?? FakeCategoryRepository.defaults();
  Get.put<AccountRepository>(accountRepo);
  Get.put<CategoryRepository>(categoryRepo);
  Get.put(WatchAccounts(accountRepo));
  Get.put(AddAccount(accountRepo));
  Get.put(UpdateAccount(accountRepo));
  Get.put(SetAccountArchived(accountRepo));
  Get.put(WatchCategories(categoryRepo));
  Get.put(AddCategory(categoryRepo));
  Get.put(UpdateCategory(categoryRepo));
  Get.put(EnsureFinanceDefaults(FakeFinanceDefaults()));
  final txRepo = transactions ?? FakeTransactionRepository(accountRepo);
  Get.put<TransactionRepository>(txRepo);
  Get.put(WatchTransactions(txRepo));
  Get.put(WatchBalanceChanges(txRepo));
  Get.put(WatchCategoryTotals(txRepo));
  Get.put(WatchPeriodTotals(txRepo));
  // A fixed "now" (13 December 2026, 16:00 in Dhaka) so dates are stable.
  DateTime fixedNow() => testNow;
  Get.put(AddTransaction(txRepo, accountRepo, categoryRepo, fixedNow));
  Get.put(UpdateTransaction(txRepo, accountRepo, categoryRepo, fixedNow));
  Get.put(AddTransfer(txRepo, accountRepo, categoryRepo, fixedNow));
  Get.put(UpdateTransfer(txRepo, accountRepo, categoryRepo, fixedNow));
  Get.put(DeleteTransaction(txRepo));
  final budgetRepo = budgets ?? FakeBudgetRepository();
  Get.put<BudgetRepository>(budgetRepo);
  Get.put(WatchBudgets(budgetRepo));
  Get.put(WatchCategorySpend(txRepo));
  Get.put(AddBudget(budgetRepo, categoryRepo));
  Get.put(UpdateBudgetAmount(budgetRepo));
  Get.put(DeleteBudget(budgetRepo));
  Get.put(CheckBudgetAlerts(budgetRepo, txRepo));

  final settingsRepo = settings ?? FakeSettingsRepository();
  Get.put<SettingsRepository>(settingsRepo);
  if (steps != null) Get.put<StepSource>(steps);
  Get.put(WatchWeekStart(settingsRepo));
  Get.put(SetWeekStart(settingsRepo));
  if (changeCurrency != null) Get.put<ChangeCurrency>(changeCurrency);
  Get.put(ThemeSetting(settingsRepo));
  Get.put(
    UserContext(
      weekStart: WatchWeekStart(settingsRepo)(),
      profile: Stream.value(repo.saved ?? UserProfile.defaults()),
      zones: FakeTimezones(),
      now: fixedNow,
    ),
  );

  // The time log, on in-memory repositories.
  final timeRepo = timeEntries ?? FakeTimeRepository();
  final activityRepo =
      activityCategories ?? FakeActivityCategoryRepository.defaults();
  Get.put<TimeRepository>(timeRepo);
  Get.put<ActivityCategoryRepository>(activityRepo);
  CalendarDay timeToday() => Get.find<UserContext>().clock.value.today();
  Get.put(WatchTimeEntries(timeRepo));
  Get.put(WatchTopics(timeRepo));
  Get.put(WatchActivityCategories(activityRepo));
  Get.put(LoadDay(timeRepo));
  Get.put(EnsureTimeDefaults(activityRepo));
  Get.put(AddTimeEntry(timeRepo, activityRepo, timeToday));
  Get.put(UpdateTimeEntry(timeRepo, activityRepo, timeToday));
  Get.put(DeleteTimeEntry(timeRepo));
  Get.put(AddActivityCategory(activityRepo));
  Get.put(WatchLearningGoal(settingsRepo));
  Get.put(SetLearningGoal(settingsRepo));

  // The health log, on an in-memory repository.
  final healthRepo = health ?? FakeHealthRepository();
  Get.put<HealthRepository>(healthRepo);
  Get.put(WatchHealthRecords(healthRepo));
  Get.put(WatchLatestHealth(healthRepo));
  Get.put(AddHealthRecord(healthRepo, fixedNow));
  Get.put(UpdateHealthRecord(healthRepo, fixedNow));
  Get.put(DeleteHealthRecord(healthRepo));

  final mealRepo = meals ?? FakeMealRepository();
  Get.put<MealRepository>(mealRepo);
  Get.put(WatchMeals(mealRepo));
  Get.put(WatchOwnFoods(mealRepo));
  Get.put(AddMeal(mealRepo, fixedNow));
  Get.put(UpdateMeal(mealRepo, fixedNow));
  Get.put(DeleteMeal(mealRepo));

  final medRepo = medicines ?? FakeMedicineRepository();
  final scheduler = reminders ?? FakeReminderScheduler();
  Get.put<MedicineRepository>(medRepo);
  Get.put(WatchMedicines(medRepo));
  Get.put(WatchDoseLogs(medRepo));
  Get.put(AddMedicine(medRepo));
  Get.put(ChangeMedicine(medRepo));
  Get.put(StopMedicine(medRepo));
  Get.put(AnswerDose(medRepo));
  Get.put<ReminderScheduler>(scheduler);
  final sync = ReminderSync(
    medicines: medRepo.watchAll(),
    scheduler: scheduler,
    today: () => Get.find<UserContext>().clock.value.today(),
    title: () => 'Time for your medicine',
    body: (m) => m.name,
  )..start();
  Get.put<ReminderSync>(sync);
  addTearDown(sync.stop);

  final goalRepo = goals ?? FakeGoalRepository();
  Get.put<GoalRepository>(goalRepo);
  Get.put(WatchGoals(goalRepo));
  Get.put(AddGoal(goalRepo));
  Get.put(ChangeGoalTarget(goalRepo));
  Get.put(DeleteGoal(goalRepo));
  final documentRepo = documents ?? FakeDocumentRepository();
  Get.put<DocumentRepository>(documentRepo);
  Get.put(WatchDocuments(documentRepo));
  Get.put(AddDocument(documentRepo));
  Get.put(UpdateDocument(documentRepo));
  Get.put(DeleteDocument(documentRepo));
  Get.put(
    SearchDocuments(
      documentRepo,
      DocumentQueryBuilder(
        DocumentLexicon.parse(
          File('assets/documents/synonyms.json').readAsStringSync(),
        ),
      ),
    ),
  );

  // The AI model manager is only there when a test asks for it.
  if (aiModels != null) {
    Get.put<ModelCatalog>(aiModels.catalog);
    Get.put<ModelStore>(aiModels.store);
    Get.put<ModelDownloader>(aiModels.downloader);
    Get.put<DeviceProfileSource>(aiModels.deviceSource);
    Get.put<LlmEngine>(aiModels.engine);
  }

  if (quickAdd) {
    final fakes = aiModels ?? AiModelFakes();
    if (!Get.isRegistered<LlmEngine>()) Get.put<LlmEngine>(fakes.engine);
    final guard = GuardrailData.parse({
      for (final n in GuardrailData.requiredFiles)
        n: File(
          '${n.startsWith('replies_') ? 'assets/i18n' : 'assets/guardrails'}/$n',
        ).readAsStringSync(),
    });
    final lexicon = QuickLexicon.parse(
      File('assets/quickadd/lexicon.json').readAsStringSync(),
    );
    Get.put<AskParser>(
      AskParser(
        AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
      ),
    );
    if (voice != null) Get.put<SpeechEngine>(voice);
    Get.put<GuardrailPipeline>(GuardrailPipeline(guard));
    Get.put<QuickLexicon>(lexicon);
    Get.put<QuickAddService>(
      QuickAddService(lexicon: lexicon, engine: Get.find<LlmEngine>()),
    );
  }

  await tester.pumpWidget(LifeOSApp(initialRoute: route));
  await tester.pump();
  return repo;
}
