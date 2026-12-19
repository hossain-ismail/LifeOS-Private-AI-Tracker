import 'package:get/get.dart';

import '../../features/finance/domain/budget_use_cases.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/steps/domain/step_source.dart';
import '../../features/steps/presentation/steps_controller.dart';
import '../../features/finance/domain/finance_use_cases.dart';
import '../../features/finance/domain/transaction_use_cases.dart';
import '../../features/finance/presentation/budgets_controller.dart';
import '../../features/finance/presentation/money_controller.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/profile/domain/profile_use_cases.dart';
import '../../features/health/domain/health_use_cases.dart';
import '../../features/health/domain/medicine_use_cases.dart';
import '../../features/health/presentation/medicines_controller.dart';
import '../../features/health/presentation/health_controller.dart';
import '../../features/time/domain/time_use_cases.dart';
import '../../features/time/presentation/time_controller.dart';
import '../shell/shell_controller.dart';
import '../translations/strings.dart';
import '../../features/dashboard/presentation/dashboard_controller.dart';
import '../../features/goals/domain/goal_use_cases.dart';
import '../../features/goals/presentation/goals_controller.dart';
import 'finance_bindings.dart';
import 'goals_bindings.dart';
import 'health_bindings.dart';
import '../edition.dart';
import 'medicine_bindings.dart';
import 'time_bindings.dart';

/// Says which objects the shell needs. GetX creates them when the page opens
/// and disposes them when it closes.
class ShellBinding extends Bindings {
  @override
  void dependencies() {
    // The tabs follow the user's modules. Before the profile objects exist
    // (they come with the open database) the shell shows every main module.
    Get.lazyPut<ShellController>(
      () => ShellController(
        profile: Get.isRegistered<WatchUserProfile>()
            ? Get.find<WatchUserProfile>()()
            : null,
        // The first time: the Cash account and the built-in categories.
        prepareFinance: Get.isRegistered<EnsureFinanceDefaults>()
            ? (profile) async {
                await Get.find<EnsureFinanceDefaults>()(
                  cashName: Strings.cashAccount.text,
                  currency: profile.currency,
                );
                // The time log's starting categories (once ever).
                if (Get.isRegistered<EnsureTimeDefaults>()) {
                  await Get.find<EnsureTimeDefaults>()();
                }
              }
            : null,
      ),
    );

    // The Money tab's state. It exists only once the finance objects do (they
    // come with the open database).
    if (Get.isRegistered<WatchTransactions>()) {
      Get.lazyPut<MoneyController>(
        () => MoneyController(
          watchTransactions: Get.find<WatchTransactions>(),
          watchAccounts: Get.find<WatchAccounts>(),
          watchCategories: Get.find<WatchCategories>(),
          watchTotals: Get.find<WatchPeriodTotals>(),
          watchBalanceChanges: Get.find<WatchBalanceChanges>(),
          context: Get.find<UserContext>(),
        ),
      );
      // Shared by the Money tab's budget card and the Budgets screen.
      if (Get.isRegistered<WatchBudgets>()) {
        Get.lazyPut<BudgetsController>(makeBudgetsController);
      }
    }

    // The Time tab's state, once the time-log objects exist.
    if (Get.isRegistered<WatchTimeEntries>() &&
        Get.isRegistered<UserContext>()) {
      Get.lazyPut<TimeController>(makeTimeController);
    }

    // The Health tab's state, once the health objects exist.
    if (Get.isRegistered<WatchHealthRecords>() &&
        Get.isRegistered<UserContext>()) {
      Get.lazyPut<HealthController>(makeHealthController);
      if (Edition.medical && Get.isRegistered<WatchMedicines>()) {
        // Shared by the Health tab's card and the Medicines screen. No timer
        // here: the screen's own controller refreshes while it is open.
        Get.lazyPut<MedicinesController>(makeMedicinesController);
      }
    }

    // The Home dashboard, once the other features' objects exist. Each card
    // uses what is registered; the rest stay empty.
    if (Get.isRegistered<UserContext>()) {
      Get.lazyPut<DashboardController>(
        () => DashboardController(
          context: Get.find<UserContext>(),
          watchTotals: Get.isRegistered<WatchPeriodTotals>()
              ? Get.find<WatchPeriodTotals>()
              : null,
          watchTime: Get.isRegistered<WatchTimeEntries>()
              ? Get.find<WatchTimeEntries>()
              : null,
          watchLatest: Get.isRegistered<WatchLatestHealth>()
              ? Get.find<WatchLatestHealth>()
              : null,
          watchTransactions: Get.isRegistered<WatchTransactions>()
              ? Get.find<WatchTransactions>()
              : null,
          watchAccounts: Get.isRegistered<WatchAccounts>()
              ? Get.find<WatchAccounts>()
              : null,
          watchActivities: Get.isRegistered<WatchActivityCategories>()
              ? Get.find<WatchActivityCategories>()
              : null,
          watchHealth: Get.isRegistered<WatchHealthRecords>()
              ? Get.find<WatchHealthRecords>()
              : null,
          watchCategories: Get.isRegistered<WatchCategories>()
              ? Get.find<WatchCategories>()
              : null,
          profile: Get.isRegistered<WatchUserProfile>()
              ? Get.find<WatchUserProfile>()()
              : null,
        ),
      );
    }

    // Step counting (shared by the Health tab and Home).
    if (Get.isRegistered<StepSource>() &&
        Get.isRegistered<SettingsRepository>() &&
        Get.isRegistered<UserContext>()) {
      Get.lazyPut<StepsController>(
        () => StepsController(
          source: Get.find<StepSource>(),
          settings: Get.find<SettingsRepository>(),
          context: Get.find<UserContext>(),
          addRecord: Get.isRegistered<AddHealthRecord>()
              ? Get.find<AddHealthRecord>()
              : null,
        ),
      );
    }

    // Goals (shared by the Goals screen and the Home card).
    if (Get.isRegistered<WatchGoals>() && Get.isRegistered<UserContext>()) {
      Get.lazyPut<GoalsController>(makeGoalsController);
    }
  }
}
