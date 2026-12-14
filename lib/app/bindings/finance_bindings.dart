import 'package:get/get.dart';

import '../../features/finance/domain/account.dart';
import '../../features/finance/domain/account_type.dart';
import '../../features/finance/domain/category.dart';
import '../../features/finance/domain/finance_repositories.dart';
import '../../features/finance/domain/finance_use_cases.dart';
import '../../features/finance/domain/transaction.dart';
import '../../features/finance/domain/transaction_type.dart';
import '../../features/finance/domain/transaction_use_cases.dart';
import '../../features/finance/presentation/account_form_controller.dart';
import '../../features/finance/presentation/accounts_controller.dart';
import '../../features/finance/presentation/categories_controller.dart';
import '../../features/finance/presentation/category_form_controller.dart';
import '../../features/finance/presentation/transaction_form_controller.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/profile/domain/currency.dart';

/// Each screen gets a fresh controller when it opens and loses it when it
/// closes. Details about what to edit arrive as the route's arguments.
class AccountsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AccountsController>(
      () => AccountsController(
        watchAccounts: Get.find<WatchAccounts>(),
        watchBalanceChanges: Get.find<WatchBalanceChanges>(),
      ),
    );
  }
}

class AccountFormBinding extends Bindings {
  @override
  void dependencies() {
    final arguments = Get.arguments;
    // A new account starts in the currency of the first account (the one the
    // user set up with), else the app default.
    Get.lazyPut<AccountFormController>(
      () => AccountFormController(
        addAccount: Get.find<AddAccount>(),
        updateAccount: Get.find<UpdateAccount>(),
        setArchived: Get.find<SetAccountArchived>(),
        defaultCurrency: Get.isRegistered<AccountsController>()
            ? (Get.find<AccountsController>().totals.firstOrNull?.key ??
                  Currencies.defaultCurrency)
            : Currencies.defaultCurrency,
        editing: arguments is Account ? arguments : null,
      ),
    );
  }
}

class CategoriesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoriesController>(
      () => CategoriesController(
        watchCategories: Get.find<WatchCategories>(),
        updateCategory: Get.find<UpdateCategory>(),
      ),
    );
  }
}

class CategoryFormBinding extends Bindings {
  @override
  void dependencies() {
    final arguments = Get.arguments;
    final map = arguments is Map ? arguments : const {};
    Get.lazyPut<CategoryFormController>(
      () => CategoryFormController(
        addCategory: Get.find<AddCategory>(),
        updateCategory: Get.find<UpdateCategory>(),
        initialType: map['type'] is CategoryType
            ? map['type'] as CategoryType
            : CategoryType.expense,
        editing: map['category'] is Category
            ? map['category'] as Category
            : null,
      ),
    );
  }
}

class TransactionFormBinding extends Bindings {
  @override
  void dependencies() {
    final arguments = Get.arguments;
    final map = arguments is Map ? arguments : const {};
    Get.lazyPut<TransactionFormController>(
      () => TransactionFormController(
        addTransaction: Get.find<AddTransaction>(),
        updateTransaction: Get.find<UpdateTransaction>(),
        addTransfer: Get.find<AddTransfer>(),
        updateTransfer: Get.find<UpdateTransfer>(),
        deleteTransaction: Get.find<DeleteTransaction>(),
        loadAccounts: () => Get.find<AccountRepository>().getAll(),
        loadCategories: () => Get.find<CategoryRepository>().getAll(),
        context: Get.find<UserContext>(),
        editing: map['entry'] is LedgerEntry
            ? map['entry'] as LedgerEntry
            : null,
        initialType: map['type'] is TransactionType
            ? map['type'] as TransactionType
            : null,
      ),
    );
  }
}
