import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/category.dart';
import '../domain/finance_use_cases.dart';
import '../domain/transaction.dart';
import '../domain/transaction_type.dart';
import '../domain/transaction_use_cases.dart';
import 'finance_labels.dart';
import 'user_context.dart';

/// One day of the list: its heading day and its lines.
class DaySection {
  const DaySection(this.day, this.entries);

  final CalendarDay day;
  final List<LedgerEntry> entries;
}

/// State of the Money tab (S07): the month, the filter, the search, and the
/// numbers at the top. Rules and sums live in the domain and the database.
class MoneyController extends GetxController {
  MoneyController({
    required WatchTransactions watchTransactions,
    required WatchAccounts watchAccounts,
    required WatchCategories watchCategories,
    required WatchPeriodTotals watchTotals,
    required WatchBalanceChanges watchBalanceChanges,
    required UserContext context,
  }) : _watchTransactions = watchTransactions,
       _watchAccounts = watchAccounts,
       _watchCategories = watchCategories,
       _watchTotals = watchTotals,
       _watchBalanceChanges = watchBalanceChanges,
       _context = context;

  final WatchTransactions _watchTransactions;
  final WatchAccounts _watchAccounts;
  final WatchCategories _watchCategories;
  final WatchPeriodTotals _watchTotals;
  final WatchBalanceChanges _watchBalanceChanges;
  final UserContext _context;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<List<Transaction>>? _listSubscription;
  StreamSubscription<Map<String, PeriodTotals>>? _totalsSubscription;

  late final Rx<CalendarMonth> month = CalendarMonth.fromDay(
    _context.clock.value.today(),
  ).obs;

  /// Which kind to show; null shows all.
  final Rxn<TransactionType> filter = Rxn<TransactionType>();

  final RxBool searching = false.obs;
  final RxString query = ''.obs;

  final RxList<Transaction> rows = <Transaction>[].obs;
  final RxList<Account> accounts = <Account>[].obs;
  final RxList<Category> categories = <Category>[].obs;
  final RxMap<String, int> balanceChanges = <String, int>{}.obs;
  final RxMap<String, PeriodTotals> totals = <String, PeriodTotals>{}.obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;
  Currency get currency => _context.currency.value;

  @override
  void onInit() {
    super.onInit();
    _subscriptions
      ..add(_watchAccounts().listen(accounts.assignAll))
      ..add(_watchCategories().listen(categories.assignAll))
      ..add(_watchBalanceChanges().listen(balanceChanges.assignAll));
    _listen();
    // A new month, a new time zone, or starting/ending a search changes what
    // is asked of the database.
    ever(month, (_) => _listen());
    ever(_context.clock, (_) => _listen());
  }

  bool get _searchesEverything => query.value.trim().isNotEmpty;

  void _listen() {
    _listSubscription?.cancel();
    _totalsSubscription?.cancel();
    final from = clock.startOfMonth(month.value);
    final to = clock.endOfMonth(month.value);
    // While searching, look through every month.
    _listSubscription =
        _watchTransactions(
          fromUtc: _searchesEverything ? null : from,
          toUtc: _searchesEverything ? null : to,
        ).listen((list) {
          rows.assignAll(list);
          loaded.value = true;
        });
    _totalsSubscription = _watchTotals(
      fromUtc: from,
      toUtc: to,
    ).listen(totals.assignAll);
  }

  // ---- what the user can do ------------------------------------------------

  CalendarMonth get currentMonth => CalendarMonth.fromDay(clock.today());

  bool get canGoNext => month.value.compareTo(currentMonth) < 0;

  void previousMonth() => month.value = month.value.addMonths(-1);

  void nextMonth() {
    if (canGoNext) month.value = month.value.addMonths(1);
  }

  void setFilter(TransactionType? type) => filter.value = type;

  void toggleSearch() {
    searching.value = !searching.value;
    if (!searching.value) setQuery('');
  }

  void setQuery(String text) {
    final before = _searchesEverything;
    query.value = text;
    // Starting or ending a search switches between "this month" and every
    // month, so ask the database again.
    if (before != _searchesEverything) _listen();
  }

  // ---- what the screen shows ----------------------------------------------

  Account? accountById(String id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The lines to show, after the kind filter and the search.
  List<LedgerEntry> get entries {
    var list = LedgerEntry.fromRows(rows);
    final type = filter.value;
    if (type != null) {
      list = list.where((e) => e.transaction.type == type).toList();
    }
    final q = query.value.trim().toLowerCase();
    if (q.isNotEmpty) list = list.where((e) => _matches(e, q)).toList();
    return list;
  }

  bool _matches(LedgerEntry entry, String q) {
    final t = entry.transaction;
    final parts = <String?>[
      t.note,
      accountById(t.accountId)?.name,
      if (entry.toAccountId != null) accountById(entry.toAccountId!)?.name,
      if (categoryById(t.categoryId) case final c?) categoryLabel(c),
      for (final item in t.items) item.name,
    ];
    return parts.any((p) => p != null && p.toLowerCase().contains(q));
  }

  /// The lines grouped by the day they happened, for the user. Order is kept
  /// (newest first).
  List<DaySection> get sections {
    final byDay = <CalendarDay, List<LedgerEntry>>{};
    for (final e in entries) {
      byDay.putIfAbsent(clock.dayOf(e.transaction.occurredAt), () => []).add(e);
    }
    return [for (final e in byDay.entries) DaySection(e.key, e.value)];
  }

  /// What is in all the active accounts of the user's own currency now.
  int get totalBalance {
    var sum = 0;
    for (final a in accounts) {
      if (a.archived || a.currency != currency) continue;
      sum += a.openingBalanceMinor + (balanceChanges[a.id] ?? 0);
    }
    return sum;
  }

  PeriodTotals get monthTotals => totals[currency.code] ?? PeriodTotals.zero;

  @override
  void onClose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _listSubscription?.cancel();
    _totalsSubscription?.cancel();
    super.onClose();
  }
}
