import '../../profile/domain/currency.dart';
import 'account.dart';
import 'account_type.dart';
import 'category.dart';
import 'finance_repositories.dart';
import 'finance_rules.dart';

class WatchAccounts {
  const WatchAccounts(this._repository);
  final AccountRepository _repository;

  Stream<List<Account>> call({bool includeArchived = true}) =>
      _repository.watchAll(includeArchived: includeArchived);
}

class AddAccount {
  const AddAccount(this._repository);
  final AccountRepository _repository;

  /// Throws [FinanceException] if the name or amount is not acceptable.
  Future<Account> call(AccountDraft draft) async {
    final problem =
        FinanceRules.nameProblem(draft.name) ??
        FinanceRules.openingBalanceProblem(draft.openingBalanceMinor);
    if (problem != null) throw FinanceException(problem);

    final name = FinanceRules.normalizeName(draft.name);
    await _ensureNameFree(_repository, name, exceptId: null);
    return _repository.add(
      AccountDraft(
        name: name,
        type: draft.type,
        currency: draft.currency,
        openingBalanceMinor: draft.openingBalanceMinor,
      ),
    );
  }
}

class UpdateAccount {
  const UpdateAccount(this._repository);
  final AccountRepository _repository;

  /// Saves the new name, type and opening balance of [changed]. Everything
  /// else (currency, order) is kept as saved.
  Future<void> call(Account changed) async {
    final saved = await _repository.byId(changed.id);
    if (saved == null) throw const FinanceException(FinanceError.notFound);

    final problem =
        FinanceRules.nameProblem(changed.name) ??
        FinanceRules.openingBalanceProblem(changed.openingBalanceMinor);
    if (problem != null) throw FinanceException(problem);

    final name = FinanceRules.normalizeName(changed.name);
    if (!changed.archived) {
      await _ensureNameFree(_repository, name, exceptId: changed.id);
    }
    await _repository.update(
      saved.copyWith(
        name: name,
        type: changed.type,
        openingBalanceMinor: changed.openingBalanceMinor,
        archived: changed.archived,
      ),
    );
  }
}

/// Hides an account from new entries, or brings it back.
class SetAccountArchived {
  const SetAccountArchived(this._repository);
  final AccountRepository _repository;

  Future<void> call(String id, {required bool archived}) async {
    final saved = await _repository.byId(id);
    if (saved == null) throw const FinanceException(FinanceError.notFound);
    if (!archived) {
      // Bringing it back must not make two live accounts with one name.
      await _ensureNameFree(_repository, saved.name, exceptId: id);
    }
    await _repository.update(saved.copyWith(archived: archived));
  }
}

Future<void> _ensureNameFree(
  AccountRepository repository,
  String name, {
  required String? exceptId,
}) async {
  final key = FinanceRules.nameKey(name);
  final live = await repository.getAll(includeArchived: false);
  final taken = live.any(
    (a) => a.id != exceptId && FinanceRules.nameKey(a.name) == key,
  );
  if (taken) throw const FinanceException(FinanceError.nameTaken);
}

class WatchCategories {
  const WatchCategories(this._repository);
  final CategoryRepository _repository;

  Stream<List<Category>> call({bool includeArchived = true}) =>
      _repository.watchAll(includeArchived: includeArchived);
}

class AddCategory {
  const AddCategory(this._repository);
  final CategoryRepository _repository;

  Future<Category> call(CategoryDraft draft) async {
    final problem = FinanceRules.nameProblem(draft.name);
    if (problem != null) throw FinanceException(problem);
    final name = FinanceRules.normalizeName(draft.name);
    await _ensureCategoryNameFree(
      _repository,
      name,
      draft.type,
      exceptId: null,
    );
    return _repository.add(
      CategoryDraft(
        name: name,
        type: draft.type,
        iconKey: draft.iconKey,
        colorValue: draft.colorValue,
      ),
    );
  }
}

class UpdateCategory {
  const UpdateCategory(this._repository);
  final CategoryRepository _repository;

  /// A built-in category keeps its fixed name (it follows the language); only
  /// its icon, colour and archived flag can change. A category the user made
  /// can also be renamed.
  Future<void> call(Category changed) async {
    final saved = await _repository.byId(changed.id);
    if (saved == null) throw const FinanceException(FinanceError.notFound);

    var name = saved.name;
    if (!saved.isBuiltIn) {
      final problem = FinanceRules.nameProblem(changed.name ?? '');
      if (problem != null) throw FinanceException(problem);
      name = FinanceRules.normalizeName(changed.name!);
      if (!changed.archived) {
        await _ensureCategoryNameFree(
          _repository,
          name,
          saved.type,
          exceptId: saved.id,
        );
      }
    }
    await _repository.update(
      saved.copyWith(
        name: name,
        iconKey: changed.iconKey,
        colorValue: changed.colorValue,
        archived: changed.archived,
      ),
    );
  }
}

Future<void> _ensureCategoryNameFree(
  CategoryRepository repository,
  String name,
  CategoryType type, {
  required String? exceptId,
}) async {
  final key = FinanceRules.nameKey(name);
  final live = await repository.getAll(includeArchived: false);
  final taken = live.any(
    (c) =>
        c.id != exceptId &&
        c.type == type &&
        c.name != null &&
        FinanceRules.nameKey(c.name!) == key,
  );
  if (taken) throw const FinanceException(FinanceError.nameTaken);
}

class EnsureFinanceDefaults {
  const EnsureFinanceDefaults(this._repository);
  final FinanceDefaultsRepository _repository;

  Future<bool> call({required String cashName, required Currency currency}) =>
      _repository.seedOnce(cashName: cashName, currency: currency);
}
