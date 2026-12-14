import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/account_type.dart';
import '../domain/category.dart';
import '../domain/default_categories.dart';
import '../domain/finance_repositories.dart';
import 'account_dao.dart';
import 'category_dao.dart';

Account _account(AccountRow row) => Account(
  id: row.id,
  name: row.name,
  type: row.type,
  // A currency we no longer offer falls back to the default so the app opens.
  currency: Currencies.byCode(row.currencyCode) ?? Currencies.defaultCurrency,
  openingBalanceMinor: row.openingBalanceMinor,
  archived: row.archived,
  sortOrder: row.sortOrder,
);

Category _category(CategoryRow row) => Category(
  id: row.id,
  systemKey: row.systemKey,
  name: row.name,
  type: row.type,
  iconKey: row.icon,
  colorValue: row.color,
  archived: row.archived,
  sortOrder: row.sortOrder,
);

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._dao);
  final AccountDao _dao;

  @override
  Stream<List<Account>> watchAll({bool includeArchived = true}) => _dao
      .watchAll(includeArchived: includeArchived)
      .map((rows) => rows.map(_account).toList());

  @override
  Future<List<Account>> getAll({bool includeArchived = true}) async =>
      (await _dao.all(includeArchived: includeArchived)).map(_account).toList();

  @override
  Future<Account?> byId(String id) async {
    final row = await _dao.byId(id);
    return row == null ? null : _account(row);
  }

  @override
  Future<Account> add(AccountDraft draft) async {
    final order = await _dao.nextSortOrder();
    final id = newId();
    await _dao.insertRow(
      AccountsCompanion.insert(
        id: Value(id),
        name: draft.name,
        type: draft.type,
        currencyCode: draft.currency.code,
        openingBalanceMinor: Value(draft.openingBalanceMinor),
        sortOrder: Value(order),
      ),
    );
    return (await byId(id))!;
  }

  @override
  Future<void> update(Account account) => _dao.updateRow(
    account.id,
    AccountsCompanion(
      name: Value(account.name),
      type: Value(account.type),
      openingBalanceMinor: Value(account.openingBalanceMinor),
      archived: Value(account.archived),
    ),
  );
}

class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._dao);
  final CategoryDao _dao;

  @override
  Stream<List<Category>> watchAll({bool includeArchived = true}) => _dao
      .watchAll(includeArchived: includeArchived)
      .map((rows) => rows.map(_category).toList());

  @override
  Future<List<Category>> getAll({bool includeArchived = true}) async =>
      (await _dao.all(includeArchived: includeArchived))
          .map(_category)
          .toList();

  @override
  Future<Category?> byId(String id) async {
    final row = await _dao.byId(id);
    return row == null ? null : _category(row);
  }

  @override
  Future<Category> add(CategoryDraft draft) async {
    final order = await _dao.nextSortOrder();
    final id = newId();
    await _dao.insertRow(
      CategoriesCompanion.insert(
        id: Value(id),
        name: Value(draft.name),
        type: draft.type,
        icon: draft.iconKey,
        color: draft.colorValue,
        sortOrder: Value(order),
      ),
    );
    return (await byId(id))!;
  }

  @override
  Future<void> update(Category category) => _dao.updateRow(
    category.id,
    CategoriesCompanion(
      name: Value(category.name),
      icon: Value(category.iconKey),
      color: Value(category.colorValue),
      archived: Value(category.archived),
    ),
  );
}

/// The setting that remembers the starting data was added.
const financeSeededSetting = 'finance_defaults_seeded';

class FinanceDefaultsRepositoryImpl implements FinanceDefaultsRepository {
  FinanceDefaultsRepositoryImpl(this._db);
  final AppDatabase _db;

  @override
  Future<bool> seedOnce({
    required String cashName,
    required Currency currency,
  }) {
    // One transaction: either everything is added together with the mark, or
    // nothing is. Transactions run one after another, so two calls at the same
    // moment cannot both add the data.
    return _db.transaction(() async {
      final marked =
          await (_db.select(_db.appSettings)
                ..where((s) => s.settingKey.equals(financeSeededSetting)))
              .getSingleOrNull();
      if (marked != null) return false;

      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              name: cashName,
              type: AccountType.cash,
              currencyCode: currency.code,
              sortOrder: const Value(0),
            ),
          );
      var order = 0;
      for (final c in DefaultCategories.all) {
        await _db
            .into(_db.categories)
            .insert(
              CategoriesCompanion.insert(
                systemKey: Value(c.key),
                type: c.type,
                icon: c.iconKey,
                color: c.colorValue,
                sortOrder: Value(order++),
              ),
            );
      }
      await _db
          .into(_db.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              settingKey: financeSeededSetting,
              settingValue: '1',
            ),
          );
      return true;
    });
  }
}
