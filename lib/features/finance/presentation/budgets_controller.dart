import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../domain/budget.dart';
import '../domain/budget_status.dart';
import '../domain/budget_use_cases.dart';
import '../domain/category.dart';
import '../domain/finance_use_cases.dart';
import '../domain/transaction.dart';
import 'user_context.dart';

/// State of the budgets: every budget with how much of it is used in the
/// current month and the current week. Sums come from the database; this
/// only joins them with the limits and the user's days.
class BudgetsController extends GetxController {
  BudgetsController({
    required WatchBudgets watchBudgets,
    required WatchCategorySpend watchSpend,
    required WatchCategories watchCategories,
    required UserContext context,
  }) : _watchBudgets = watchBudgets,
       _watchSpend = watchSpend,
       _watchCategories = watchCategories,
       _context = context;

  final WatchBudgets _watchBudgets;
  final WatchCategorySpend _watchSpend;
  final WatchCategories _watchCategories;
  final UserContext _context;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Map<BudgetPeriod, StreamSubscription<List<CategorySpend>>> _spendSubs =
      {};

  /// Which kind of budgets the screen shows.
  final Rx<BudgetPeriod> period = BudgetPeriod.monthly.obs;

  final RxList<Budget> budgets = <Budget>[].obs;
  final RxList<Category> categories = <Category>[].obs;
  final RxMap<BudgetPeriod, List<CategorySpend>> spends =
      <BudgetPeriod, List<CategorySpend>>{}.obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;

  @override
  void onInit() {
    super.onInit();
    _subscriptions
      ..add(
        _watchBudgets().listen((list) {
          budgets.assignAll(list);
          loaded.value = true;
        }),
      )
      ..add(_watchCategories().listen(categories.assignAll));
    _listenSpend();
    // A new time zone or first day of the week moves the periods.
    ever(_context.clock, (_) => _listenSpend());
    ever(_context.weekStart, (_) => _listenSpend());
  }

  PeriodRange rangeOf(BudgetPeriod p) => BudgetPeriods.containing(
    p,
    clock.today(),
    clock,
    weekStart: _context.weekStart.value,
  );

  void _listenSpend() {
    for (final p in BudgetPeriod.values) {
      _spendSubs[p]?.cancel();
      _spendSubs[p] = _watchSpend(rangeOf(p)).listen((list) {
        spends[p] = list;
        spends.refresh();
      });
    }
  }

  void setPeriod(BudgetPeriod value) => period.value = value;

  // ---- what the screens show -------------------------------------------------

  List<BudgetStatus> statusesFor(BudgetPeriod p) {
    final range = rangeOf(p);
    final today = clock.today();
    return [
      for (final b in budgets)
        if (b.period == p && range.endExclusive.compareTo(b.startDay) > 0)
          BudgetCalculator.status(
            b,
            BudgetSpend.of(b, spends[p] ?? const []),
            range,
            today,
          ),
    ];
  }

  List<BudgetStatus> get statuses => statusesFor(period.value);

  BudgetStatus? get total =>
      statuses.where((s) => s.budget.isTotal).firstOrNull;

  /// The category budgets, the fullest first so the ones needing attention
  /// are at the top.
  List<BudgetStatus> get categoryStatuses {
    final list = statuses.where((s) => !s.budget.isTotal).toList()
      ..sort((a, b) => b.percent.compareTo(a.percent));
    return list;
  }

  /// The budget shown on the Money tab: this month's total budget, else this
  /// week's, else none.
  BudgetStatus? get summary =>
      statusesFor(BudgetPeriod.monthly)
          .where((s) => s.budget.isTotal)
          .firstOrNull ??
      statusesFor(BudgetPeriod.weekly)
          .where((s) => s.budget.isTotal)
          .firstOrNull;

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  void onClose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    for (final s in _spendSubs.values) {
      s.cancel();
    }
    super.onClose();
  }
}
