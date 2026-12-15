import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/budget_repository.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';
import 'package:lifeos/features/finance/domain/finance_repositories.dart';
import 'package:lifeos/features/finance/domain/item_unit.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_repository.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/settings/domain/settings_repository.dart';
import 'package:lifeos/shared/time/user_clock.dart';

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

/// Transactions kept in memory. It follows the same rules as the real
/// storage (newest first, deleted ones hidden, transfers in two rows, totals
/// without transfers) so screens can be tested without a database.
class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository(this._accounts, [List<Transaction>? start])
    : _items = [...?start];

  final FakeAccountRepository _accounts;
  final List<Transaction> _items;
  final Set<String> _deleted = {};
  final _changes = StreamController<void>.broadcast();

  List<Transaction> get items =>
      _items.where((t) => !_deleted.contains(t.id)).toList();

  /// A fixed set around 13 December 2026: lunch, bus fare and groceries today;
  /// salary and a transfer yesterday; an expense in November.
  factory FakeTransactionRepository.sample(FakeAccountRepository accounts) {
    Transaction t(
      String id,
      TransactionType type,
      String account,
      String? category,
      int amount,
      DateTime at, {
      String? note,
      TransferDirection? direction,
      String? group,
      List<TransactionItem> items = const [],
    }) => Transaction(
      id: id,
      type: type,
      accountId: account,
      categoryId: category,
      amountMinor: amount,
      direction: direction,
      occurredAt: at,
      note: note,
      transferGroupId: group,
      source: TransactionSource.manual,
      items: items,
    );
    // 10:00 UTC is 16:00 in Dhaka, on 13 December.
    final today = DateTime.utc(2026, 12, 13, 10);
    final yesterday = DateTime.utc(2026, 12, 12, 10);
    return FakeTransactionRepository(accounts, [
      t(
        't1',
        TransactionType.expense,
        'a1',
        'c-food',
        25000,
        today,
        note: 'Lunch',
      ),
      t(
        't2',
        TransactionType.expense,
        'a2',
        'c-transport',
        6000,
        today.subtract(const Duration(hours: 1)),
        note: 'Bus fare',
      ),
      t(
        't3',
        TransactionType.expense,
        'a1',
        'c-groceries',
        18000,
        today.subtract(const Duration(hours: 2)),
        items: const [
          TransactionItem(
            name: 'Eggs',
            quantityMilli: 2000,
            unit: ItemUnit.hali,
            amountMinor: 10000,
          ),
          TransactionItem(
            name: 'Onion',
            quantityMilli: 1000,
            unit: ItemUnit.kg,
            amountMinor: 8000,
          ),
        ],
      ),
      t(
        't4',
        TransactionType.income,
        'a2',
        'c-salary',
        5000000,
        yesterday,
        note: 'Salary',
      ),
      t(
        't5',
        TransactionType.transfer,
        'a1',
        null,
        200000,
        yesterday.subtract(const Duration(hours: 1)),
        direction: TransferDirection.outgoing,
        group: 'g1',
      ),
      t(
        't6',
        TransactionType.transfer,
        'a2',
        null,
        200000,
        yesterday.subtract(const Duration(hours: 1)),
        direction: TransferDirection.incoming,
        group: 'g1',
      ),
      t(
        't7',
        TransactionType.expense,
        'a1',
        'c-rent',
        1200000,
        DateTime.utc(2026, 11, 5, 8),
        note: 'Rent',
      ),
      // 20:00 UTC on the 12th is already 02:00 on the 13th in Dhaka: for the
      // user it is today, though UTC still says yesterday.
      t(
        't8',
        TransactionType.expense,
        'a1',
        'c-food',
        20000,
        DateTime.utc(2026, 12, 12, 20),
        note: 'Late snack',
      ),
      // A second currency in the same month: dollars are never added to taka.
      t(
        't9',
        TransactionType.expense,
        'a3',
        'c-food',
        1200,
        today.subtract(const Duration(hours: 3)),
        note: 'Coffee',
      ),
    ]);
  }

  List<Transaction> _view({DateTime? fromUtc, DateTime? toUtc}) {
    final list = items.where((t) {
      if (fromUtc != null && t.occurredAt.isBefore(fromUtc)) return false;
      if (toUtc != null && !t.occurredAt.isBefore(toUtc)) return false;
      return true;
    }).toList();
    // Newest first; among equal moments the one added later first.
    final order = {for (var i = 0; i < _items.length; i++) _items[i].id: i};
    list.sort((a, b) {
      final byTime = b.occurredAt.compareTo(a.occurredAt);
      return byTime != 0 ? byTime : order[b.id]!.compareTo(order[a.id]!);
    });
    return list;
  }

  @override
  Stream<List<Transaction>> watch({DateTime? fromUtc, DateTime? toUtc}) async* {
    yield _view(fromUtc: fromUtc, toUtc: toUtc);
    await for (final _ in _changes.stream) {
      yield _view(fromUtc: fromUtc, toUtc: toUtc);
    }
  }

  @override
  Future<Transaction?> byId(String id) async {
    for (final t in items) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Future<List<Transaction>> group(String groupId) async =>
      items.where((t) => t.transferGroupId == groupId).toList();

  @override
  Future<Transaction> addSimple(TransactionDraft d) async {
    final t = Transaction(
      id: newId(),
      type: d.type,
      accountId: d.accountId,
      categoryId: d.categoryId,
      amountMinor: d.amountMinor,
      direction: null,
      occurredAt: d.occurredAt,
      note: d.note,
      transferGroupId: null,
      source: d.source,
      items: d.items,
    );
    _items.add(t);
    _changes.add(null);
    return t;
  }

  @override
  Future<List<Transaction>> addTransfer(TransferDraft d) async {
    final group = newId();
    Transaction row(String account, TransferDirection direction) => Transaction(
      id: newId(),
      type: TransactionType.transfer,
      accountId: account,
      categoryId: null,
      amountMinor: d.amountMinor,
      direction: direction,
      occurredAt: d.occurredAt,
      note: d.note,
      transferGroupId: group,
      source: d.source,
      items: const [],
    );
    final rows = [
      row(d.fromAccountId, TransferDirection.outgoing),
      row(d.toAccountId, TransferDirection.incoming),
    ];
    _items.addAll(rows);
    _changes.add(null);
    return rows;
  }

  Transaction _replace(String id, Transaction Function(Transaction) change) {
    final i = _items.indexWhere((t) => t.id == id);
    return _items[i] = change(_items[i]);
  }

  @override
  Future<void> updateSimple(String id, TransactionDraft d) async {
    _replace(
      id,
      (t) => Transaction(
        id: t.id,
        type: d.type,
        accountId: d.accountId,
        categoryId: d.categoryId,
        amountMinor: d.amountMinor,
        direction: null,
        occurredAt: d.occurredAt,
        note: d.note,
        transferGroupId: null,
        source: t.source,
        items: d.items,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> updateTransfer(String groupId, TransferDraft d) async {
    for (final t in items.where((t) => t.transferGroupId == groupId)) {
      final outgoing = t.direction == TransferDirection.outgoing;
      _replace(
        t.id,
        (t) => Transaction(
          id: t.id,
          type: t.type,
          accountId: outgoing ? d.fromAccountId : d.toAccountId,
          categoryId: null,
          amountMinor: d.amountMinor,
          direction: t.direction,
          occurredAt: d.occurredAt,
          note: d.note,
          transferGroupId: t.transferGroupId,
          source: t.source,
          items: const [],
        ),
      );
    }
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    final t = await byId(id);
    if (t == null) return;
    final group = t.transferGroupId;
    for (final row in items) {
      if (row.id == id || (group != null && row.transferGroupId == group)) {
        _deleted.add(row.id);
      }
    }
    _changes.add(null);
  }

  Map<String, int> _balanceChanges() {
    final map = <String, int>{};
    for (final t in items) {
      map[t.accountId] = (map[t.accountId] ?? 0) + t.balanceEffect;
    }
    return map;
  }

  @override
  Stream<Map<String, int>> watchBalanceChanges() async* {
    yield _balanceChanges();
    await for (final _ in _changes.stream) {
      yield _balanceChanges();
    }
  }

  Map<String, PeriodTotals> _totals(DateTime from, DateTime to) {
    final income = <String, int>{};
    final expense = <String, int>{};
    for (final t in _view(fromUtc: from, toUtc: to)) {
      if (t.isTransfer) continue;
      final code = _accounts.items
          .firstWhere((a) => a.id == t.accountId)
          .currency
          .code;
      final target = t.type == TransactionType.income ? income : expense;
      target[code] = (target[code] ?? 0) + t.amountMinor;
    }
    return {
      for (final code in {...income.keys, ...expense.keys})
        code: PeriodTotals(
          incomeMinor: income[code] ?? 0,
          expenseMinor: expense[code] ?? 0,
        ),
    };
  }

  List<CategorySpend> _spend(DateTime from, DateTime to) {
    final sums = <(String?, String), int>{};
    for (final t in _view(fromUtc: from, toUtc: to)) {
      if (t.type != TransactionType.expense) continue;
      final code = _accounts.items
          .firstWhere((a) => a.id == t.accountId)
          .currency
          .code;
      final key = (t.categoryId, code);
      sums[key] = (sums[key] ?? 0) + t.amountMinor;
    }
    return [
      for (final e in sums.entries)
        CategorySpend(
          categoryId: e.key.$1,
          currencyCode: e.key.$2,
          spentMinor: e.value,
        ),
    ];
  }

  @override
  Future<List<CategorySpend>> spendByCategory({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async => _spend(fromUtc, toUtc);

  List<CategorySpend> _totalsOf(
    TransactionType type,
    DateTime from,
    DateTime to,
  ) {
    final sums = <(String?, String), int>{};
    for (final t in _view(fromUtc: from, toUtc: to)) {
      if (t.type != type) continue;
      final code = _accounts.items
          .firstWhere((a) => a.id == t.accountId)
          .currency
          .code;
      final key = (t.categoryId, code);
      sums[key] = (sums[key] ?? 0) + t.amountMinor;
    }
    return [
      for (final e in sums.entries)
        CategorySpend(
          categoryId: e.key.$1,
          currencyCode: e.key.$2,
          spentMinor: e.value,
        ),
    ];
  }

  @override
  Stream<List<CategorySpend>> watchCategoryTotals({
    required TransactionType type,
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async* {
    yield _totalsOf(type, fromUtc, toUtc);
    await for (final _ in _changes.stream) {
      yield _totalsOf(type, fromUtc, toUtc);
    }
  }

  @override
  Stream<List<CategorySpend>> watchSpendByCategory({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async* {
    yield _spend(fromUtc, toUtc);
    await for (final _ in _changes.stream) {
      yield _spend(fromUtc, toUtc);
    }
  }

  @override
  Stream<Map<String, PeriodTotals>> watchTotals({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async* {
    yield _totals(fromUtc, toUtc);
    await for (final _ in _changes.stream) {
      yield _totals(fromUtc, toUtc);
    }
  }
}

/// Settings kept in memory, announcing changes like the real ones.
class FakeSettingsRepository implements SettingsRepository {
  final Map<String, String> values = {};
  final _changes = StreamController<String>.broadcast();

  @override
  Future<String?> get(String key) async => values[key];

  @override
  Stream<String?> watch(String key) async* {
    yield values[key];
    await for (final changed in _changes.stream) {
      if (changed == key) yield values[key];
    }
  }

  @override
  Future<void> set(String key, String value) async {
    values[key] = value;
    _changes.add(key);
  }
}

/// Budgets kept in memory.
class FakeBudgetRepository implements BudgetRepository {
  FakeBudgetRepository([List<Budget>? start]) : _items = [...?start];

  /// A monthly total of 30,000, a Food budget of 550 (the sample spending is
  /// at 81% of it), a Groceries budget of 100 (over, at 180%) and a weekly
  /// total of 10,000.
  factory FakeBudgetRepository.sample() {
    Budget b(String id, String? category, int amount, BudgetPeriod period) =>
        Budget(
          id: id,
          categoryId: category,
          amountMinor: amount,
          period: period,
          currencyCode: 'BDT',
          startDay: const CalendarDay(2026, 12, 1),
        );
    return FakeBudgetRepository([
      b('b1', null, 3000000, BudgetPeriod.monthly),
      b('b2', 'c-food', 55000, BudgetPeriod.monthly),
      b('b3', 'c-groceries', 10000, BudgetPeriod.monthly),
      b('b4', null, 1000000, BudgetPeriod.weekly),
    ]);
  }

  final List<Budget> _items;
  final _changes = StreamController<void>.broadcast();

  /// Reading the budgets fails (to test that saving still works).
  bool failReads = false;

  List<Budget> get items => List.unmodifiable(_items);

  @override
  Stream<List<Budget>> watchAll() async* {
    yield items;
    await for (final _ in _changes.stream) {
      yield items;
    }
  }

  @override
  Future<List<Budget>> getAll() async {
    if (failReads) throw StateError('database busy');
    return items;
  }

  @override
  Future<Budget?> byId(String id) async {
    for (final b in _items) {
      if (b.id == id) return b;
    }
    return null;
  }

  @override
  Future<Budget> add(BudgetDraft d) async {
    final budget = Budget(
      id: newId(),
      categoryId: d.categoryId,
      amountMinor: d.amountMinor,
      period: d.period,
      currencyCode: d.currencyCode,
      startDay: d.startDay,
    );
    _items.add(budget);
    _changes.add(null);
    return budget;
  }

  @override
  Future<void> updateAmount(String id, int amountMinor) async {
    final i = _items.indexWhere((b) => b.id == id);
    _items[i] = _items[i].copyWith(amountMinor: amountMinor);
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((b) => b.id == id);
    _changes.add(null);
  }
}
