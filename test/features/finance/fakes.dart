import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';
import 'package:lifeos/features/finance/domain/finance_repositories.dart';
import 'package:lifeos/features/profile/domain/currency.dart';

/// Accounts kept in memory, in the order they were added.
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository([List<Account>? start]) : _items = [...?start];

  /// Three realistic accounts: two in taka, one in dollars, one archived.
  factory FakeAccountRepository.sample() => FakeAccountRepository([
    Account(
      id: 'a1',
      name: 'bKash',
      type: AccountType.mobile,
      currency: Currencies.bdt,
      openingBalanceMinor: 842000,
      archived: false,
      sortOrder: 0,
    ),
    Account(
      id: 'a2',
      name: 'DBBL',
      type: AccountType.bank,
      currency: Currencies.bdt,
      openingBalanceMinor: 3100000,
      archived: false,
      sortOrder: 1,
    ),
    Account(
      id: 'a3',
      name: 'PayPal',
      type: AccountType.other,
      currency: Currencies.byCode('USD')!,
      openingBalanceMinor: 12000,
      archived: false,
      sortOrder: 2,
    ),
    Account(
      id: 'a4',
      name: 'Old wallet',
      type: AccountType.cash,
      currency: Currencies.bdt,
      openingBalanceMinor: 0,
      archived: true,
      sortOrder: 3,
    ),
  ]);

  final List<Account> _items;
  final _changes = StreamController<void>.broadcast();
  int addCalls = 0;
  int updateCalls = 0;

  List<Account> get items => List.unmodifiable(_items);

  List<Account> _view(bool includeArchived) =>
      _items.where((a) => includeArchived || !a.archived).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  @override
  Stream<List<Account>> watchAll({bool includeArchived = true}) async* {
    yield _view(includeArchived);
    await for (final _ in _changes.stream) {
      yield _view(includeArchived);
    }
  }

  @override
  Future<List<Account>> getAll({bool includeArchived = true}) async =>
      _view(includeArchived);

  @override
  Future<Account?> byId(String id) async {
    for (final a in _items) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<Account> add(AccountDraft draft) async {
    addCalls++;
    final account = Account(
      id: newId(),
      name: draft.name,
      type: draft.type,
      currency: draft.currency,
      openingBalanceMinor: draft.openingBalanceMinor,
      archived: false,
      sortOrder: _items.length,
    );
    _items.add(account);
    _changes.add(null);
    return account;
  }

  @override
  Future<void> update(Account account) async {
    updateCalls++;
    final i = _items.indexWhere((a) => a.id == account.id);
    _items[i] = account;
    _changes.add(null);
  }
}

class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository([List<Category>? start]) : _items = [...?start];

  /// The built-in categories, as the app seeds them.
  factory FakeCategoryRepository.defaults() {
    var order = 0;
    return FakeCategoryRepository([
      for (final c in DefaultCategories.all)
        Category(
          id: 'c-${c.key}',
          systemKey: c.key,
          name: null,
          type: c.type,
          iconKey: c.iconKey,
          colorValue: c.colorValue,
          archived: false,
          sortOrder: order++,
        ),
    ]);
  }

  final List<Category> _items;
  final _changes = StreamController<void>.broadcast();

  List<Category> get items => List.unmodifiable(_items);

  List<Category> _view(bool includeArchived) =>
      _items.where((c) => includeArchived || !c.archived).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  @override
  Stream<List<Category>> watchAll({bool includeArchived = true}) async* {
    yield _view(includeArchived);
    await for (final _ in _changes.stream) {
      yield _view(includeArchived);
    }
  }

  @override
  Future<List<Category>> getAll({bool includeArchived = true}) async =>
      _view(includeArchived);

  @override
  Future<Category?> byId(String id) async {
    for (final c in _items) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<Category> add(CategoryDraft draft) async {
    final category = Category(
      id: newId(),
      systemKey: null,
      name: draft.name,
      type: draft.type,
      iconKey: draft.iconKey,
      colorValue: draft.colorValue,
      archived: false,
      sortOrder: _items.length,
    );
    _items.add(category);
    _changes.add(null);
    return category;
  }

  @override
  Future<void> update(Category category) async {
    final i = _items.indexWhere((c) => c.id == category.id);
    _items[i] = category;
    _changes.add(null);
  }
}

/// Counts how often the starting data was requested.
class FakeFinanceDefaults implements FinanceDefaultsRepository {
  int calls = 0;
  String? lastCashName;
  Currency? lastCurrency;
  bool fail = false;

  @override
  Future<bool> seedOnce({
    required String cashName,
    required Currency currency,
  }) async {
    calls++;
    lastCashName = cashName;
    lastCurrency = currency;
    if (fail) throw StateError('database busy');
    return true;
  }
}
