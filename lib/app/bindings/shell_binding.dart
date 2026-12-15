import 'package:get/get.dart';

import '../../features/finance/domain/budget_use_cases.dart';
import '../../features/finance/domain/finance_use_cases.dart';
import '../../features/finance/domain/transaction_use_cases.dart';
import '../../features/finance/presentation/budgets_controller.dart';
import '../../features/finance/presentation/money_controller.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/profile/domain/profile_use_cases.dart';
import '../shell/shell_controller.dart';
import '../translations/strings.dart';
import 'finance_bindings.dart';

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
            ? (profile) => Get.find<EnsureFinanceDefaults>()(
                cashName: Strings.cashAccount.text,
                currency: profile.currency,
              )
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
  }
}
