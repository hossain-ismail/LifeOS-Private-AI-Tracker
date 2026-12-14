import '../../profile/domain/currency.dart';
import 'account.dart';
import 'category.dart';

abstract class AccountRepository {
  /// Accounts in the order the user sees them. Deleted ones never appear.
  Stream<List<Account>> watchAll({bool includeArchived = true});
  Future<List<Account>> getAll({bool includeArchived = true});
  Future<Account?> byId(String id);

  /// Adds the account at the end of the list and returns it.
  Future<Account> add(AccountDraft draft);

  /// Saves a changed name, type, opening balance or archived flag. The
  /// currency never changes, because old transactions are in it.
  Future<void> update(Account account);
}

abstract class CategoryRepository {
  Stream<List<Category>> watchAll({bool includeArchived = true});
  Future<List<Category>> getAll({bool includeArchived = true});
  Future<Category?> byId(String id);
  Future<Category> add(CategoryDraft draft);
  Future<void> update(Category category);
}

abstract class FinanceDefaultsRepository {
  /// Adds the starting account and categories, once ever. Returns true if it
  /// added them now, false if that was done before (even if the user later
  /// deleted everything, nothing comes back).
  Future<bool> seedOnce({required String cashName, required Currency currency});
}
