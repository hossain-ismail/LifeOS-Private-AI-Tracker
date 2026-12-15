import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../profile/domain/currency.dart';
import '../domain/category.dart';
import '../domain/finance_use_cases.dart';
import '../domain/report_math.dart';
import '../domain/transaction.dart';
import '../domain/transaction_type.dart';
import '../domain/transaction_use_cases.dart';
import 'user_context.dart';

enum ReportTab { spending, income, savings }

/// State of the reports screen (S11): which month and tab, and the numbers
/// for them. The sums come from the database; this keeps the latest of each
/// and hands them to the report maths.
class ReportsController extends GetxController {
  ReportsController({
    required WatchCategoryTotals watchCategoryTotals,
    required WatchPeriodTotals watchPeriodTotals,
    required WatchCategories watchCategories,
    required UserContext context,
  }) : _watchCategoryTotals = watchCategoryTotals,
       _watchPeriodTotals = watchPeriodTotals,
       _watchCategories = watchCategories,
       _context = context;

  final WatchCategoryTotals _watchCategoryTotals;
  final WatchPeriodTotals _watchPeriodTotals;
  final WatchCategories _watchCategories;
  final UserContext _context;

  StreamSubscription<List<Category>>? _categorySub;
  StreamSubscription<List<CategorySpend>>? _totalsSub;
  final List<StreamSubscription<Map<String, PeriodTotals>>> _monthSubs = [];

  late final Rx<CalendarMonth> month = CalendarMonth.fromDay(
    _context.clock.value.today(),
  ).obs;
  final Rx<ReportTab> tab = ReportTab.spending.obs;

  final RxList<Category> categories = <Category>[].obs;
  final RxList<CategorySpend> categoryTotals = <CategorySpend>[].obs;

  /// The totals of each of the six months, by month.
  final RxMap<CalendarMonth, Map<String, PeriodTotals>> monthTotals =
      <CalendarMonth, Map<String, PeriodTotals>>{}.obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;
  Currency get currency => _context.currency.value;

  @override
  void onInit() {
    super.onInit();
    _categorySub = _watchCategories().listen(categories.assignAll);
    _listen();
    ever(month, (_) => _listen());
    ever(tab, (_) => _listenCategoryTotals());
    ever(_context.clock, (_) => _listen());
  }

  CalendarMonth get currentMonth => CalendarMonth.fromDay(clock.today());

  bool get canGoNext => month.value.compareTo(currentMonth) < 0;
  void previousMonth() => month.value = month.value.addMonths(-1);
  void nextMonth() {
    if (canGoNext) month.value = month.value.addMonths(1);
  }

  void setTab(ReportTab value) => tab.value = value;

  void _listen() {
    _listenCategoryTotals();
    for (final s in _monthSubs) {
      s.cancel();
    }
    _monthSubs.clear();
    monthTotals.clear();
    for (final m in ReportMath.lastMonths(month.value)) {
      _monthSubs.add(
        _watchPeriodTotals(
          fromUtc: clock.startOfMonth(m),
          toUtc: clock.endOfMonth(m),
        ).listen((totals) {
          monthTotals[m] = totals;
          monthTotals.refresh();
          loaded.value = true;
        }),
      );
    }
  }

  void _listenCategoryTotals() {
    _totalsSub?.cancel();
    if (tab.value == ReportTab.savings) {
      categoryTotals.clear();
      return;
    }
    _totalsSub = _watchCategoryTotals(
      type: tab.value == ReportTab.income
          ? TransactionType.income
          : TransactionType.expense,
      fromUtc: clock.startOfMonth(month.value),
      toUtc: clock.endOfMonth(month.value),
    ).listen(categoryTotals.assignAll);
  }

  // ---- what the screen shows ------------------------------------------------

  CategoryBreakdown get breakdown =>
      CategoryBreakdown.of(categoryTotals, currencyCode: currency.code);

  /// Six months, oldest first, in the user's currency.
  List<MonthPoint> get series => [
    for (final m in ReportMath.lastMonths(month.value))
      MonthPoint(
        month: m,
        incomeMinor:
            (monthTotals[m]?[currency.code] ?? PeriodTotals.zero).incomeMinor,
        expenseMinor:
            (monthTotals[m]?[currency.code] ?? PeriodTotals.zero).expenseMinor,
      ),
  ];

  MonthPoint get selected => series.last;
  MonthPoint get previous => series[series.length - 2];

  /// The values the bar chart of the current tab draws.
  List<int> get barValues => [
    for (final p in series)
      switch (tab.value) {
        ReportTab.spending => p.expenseMinor,
        ReportTab.income => p.incomeMinor,
        ReportTab.savings => p.savedMinor,
      },
  ];

  /// The change from last month for spending or income, or null.
  int? get change {
    final now = tab.value == ReportTab.income
        ? selected.incomeMinor
        : selected.expenseMinor;
    final before = tab.value == ReportTab.income
        ? previous.incomeMinor
        : previous.expenseMinor;
    return ReportMath.changePercent(now, before);
  }

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  void onClose() {
    _categorySub?.cancel();
    _totalsSub?.cancel();
    for (final s in _monthSubs) {
      s.cancel();
    }
    super.onClose();
  }
}
