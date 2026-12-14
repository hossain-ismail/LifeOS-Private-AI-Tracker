import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/finance_repositories_impl.dart';
import 'domain/finance_repositories.dart';
import 'domain/finance_use_cases.dart';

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

  Get.put(WatchAccounts(accounts), permanent: true);
  Get.put(AddAccount(accounts), permanent: true);
  Get.put(UpdateAccount(accounts), permanent: true);
  Get.put(SetAccountArchived(accounts), permanent: true);
  Get.put(WatchCategories(categories), permanent: true);
  Get.put(AddCategory(categories), permanent: true);
  Get.put(UpdateCategory(categories), permanent: true);
  Get.put(EnsureFinanceDefaults(defaults), permanent: true);
}
