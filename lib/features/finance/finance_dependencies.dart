import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import '../profile/domain/profile_use_cases.dart';
import '../settings/domain/week_start.dart';
import '../profile/domain/timezone_service.dart';
import 'data/budget_repository_impl.dart';
import 'data/finance_repositories_impl.dart';
import 'data/transaction_repository_impl.dart';
import 'domain/finance_repositories.dart';
import 'domain/budget_repository.dart';
import 'domain/budget_use_cases.dart';
import 'domain/finance_use_cases.dart';
import 'domain/transaction_repository.dart';
import 'domain/transaction_use_cases.dart';
import 'presentation/user_context.dart';

/// Creates the finance objects once the database is open and makes them
/// available to the screens. Safe to call again.
void registerFinanceDependencies(AppDatabase database) {
  if (Get.isRegistered<AccountRepository>()) return;

  final accounts = AccountRepositoryImpl(database.accountDao);
  final categories = CategoryRepositoryImpl(database.categoryDao);
  final defaults = FinanceDefaultsRepositoryImpl(database);

  Get.put<AccountRepository>(accounts, permanent: true);
  Get.put<CategoryRepository>(categories, permanent: true);
  Get.put<FinanceDefaultsRepository>(defaults, permanent: true);
  final transactions = TransactionRepositoryImpl(database);
  Get.put<TransactionRepository>(transactions, permanent: true);

  Get.put(WatchAccounts(accounts), permanent: true);
  Get.put(AddAccount(accounts), permanent: true);
  Get.put(UpdateAccount(accounts), permanent: true);
  Get.put(SetAccountArchived(accounts), permanent: true);
  Get.put(WatchCategories(categories), permanent: true);
  Get.put(AddCategory(categories), permanent: true);
  Get.put(UpdateCategory(categories), permanent: true);
  Get.put(EnsureFinanceDefaults(defaults), permanent: true);

  DateTime now() => DateTime.now().toUtc();
  Get.put(WatchTransactions(transactions), permanent: true);
  Get.put(WatchBalanceChanges(transactions), permanent: true);
  Get.put(WatchCategoryTotals(transactions), permanent: true);
  Get.put(WatchPeriodTotals(transactions), permanent: true);
  Get.put(
    AddTransaction(transactions, accounts, categories, now),
    permanent: true,
  );
  Get.put(
    UpdateTransaction(transactions, accounts, categories, now),
    permanent: true,
  );
  Get.put(
    AddTransfer(transactions, accounts, categories, now),
    permanent: true,
  );
  Get.put(
    UpdateTransfer(transactions, accounts, categories, now),
    permanent: true,
  );
  Get.put(DeleteTransaction(transactions), permanent: true);

  final budgetRepository = BudgetRepositoryImpl(database.budgetDao);
  Get.put<BudgetRepository>(budgetRepository, permanent: true);
  Get.put(WatchBudgets(budgetRepository), permanent: true);
  Get.put(WatchCategorySpend(transactions), permanent: true);
  Get.put(AddBudget(budgetRepository, categories), permanent: true);
  Get.put(UpdateBudgetAmount(budgetRepository), permanent: true);
  Get.put(DeleteBudget(budgetRepository), permanent: true);
  Get.put(CheckBudgetAlerts(budgetRepository, transactions), permanent: true);

  Get.put(
    UserContext(
      profile: Get.find<WatchUserProfile>()(),
      weekStart: Get.find<WatchWeekStart>()(),
      zones: Get.find<TimezoneService>(),
    ),
    permanent: true,
  );
}
