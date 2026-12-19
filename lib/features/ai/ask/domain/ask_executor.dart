import '../../../../app/edition.dart';

import 'dart:math' as math;

import '../../../../shared/time/user_clock.dart';
import '../../../documents/domain/document.dart';
import '../../../finance/domain/account.dart';
import '../../../finance/domain/account_type.dart';
import '../../../finance/domain/budget.dart';
import '../../../finance/domain/budget_status.dart';
import '../../../finance/domain/category.dart';
import '../../../finance/domain/transaction.dart';
import '../../../finance/domain/transaction_type.dart';
import '../../../goals/domain/goal.dart';
import '../../../goals/domain/goal_math.dart';
import '../../../goals/domain/goal_rules.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/domain/medicine.dart';
import '../../../health/domain/medicine_rules.dart';
import '../../../profile/domain/currency.dart';
import '../../../steps/domain/step_log.dart';
import '../../../time/domain/time_entry.dart';
import 'ask_period.dart';
import 'ask_query.dart';
import 'ask_result.dart';
import 'usual_month.dart';
import 'month_forecast.dart';
import 'purchases.dart';

/// The user's records, as plain lists, for answering a question.
class AskData {
  const AskData({
    required this.transactions,
    required this.accounts,
    required this.categories,
    required this.timeEntries,
    required this.activities,
    required this.health,
    required this.clock,
    required this.weekStart,
    required this.currency,
    this.documentHits = const [],
    this.budgets = const [],
    this.goals = const [],
    this.medicines = const [],
    this.doseLogs = const [],
    this.steps,
  });

  final List<Transaction> transactions;
  final List<Account> accounts;
  final List<Category> categories;
  final List<TimeEntry> timeEntries;
  final List<ActivityCategory> activities;
  final List<HealthRecord> health;
  final UserClock clock;
  final int weekStart;
  final Currency currency;

  final List<Budget> budgets;
  final List<Goal> goals;
  final List<Medicine> medicines;
  final List<DoseLog> doseLogs;

  /// The steps counted on this phone, or null when it cannot be read.
  final StepLog? steps;

  /// Passages already found in the user's documents for this question.
  final List<DocumentHit> documentHits;
}

/// Runs a parsed question on the user's data. All the arithmetic is here, in
/// Dart; the model and the rules only chose what to ask.
class AskExecutor {
  AskExecutor(this.data)
    : _periods = PeriodResolver(clock: data.clock, weekStart: data.weekStart);

  final AskData data;
  final PeriodResolver _periods;

  static const Map<String, String> _expenseKeys = {
    'Food': 'food',
    'Groceries': 'groceries',
    'Transport': 'transport',
    'Rent': 'rent',
    'Bills': 'bills',
    'Shopping': 'shopping',
    'Health': 'health',
    'Education': 'education',
    'Entertainment': 'entertainment',
    'Salary': 'salary',
    'Business': 'business',
    'Gift': 'gift',
  };
  static const Map<String, String> _activityKeys = {
    'Learning': 'learning',
    'Work': 'work',
    'Reading': 'reading',
    'Household': 'household',
    'Hobby': 'hobby',
  };

  /// Blood pressure, sugar, heart rate and medicines are not part of the
  /// Google Play edition, so they are answered as "not something I track".
  static bool _isMedical(AskQuery q) =>
      q.tool == AskTool.medicationAdherence ||
      q.metric == AskMetric.bp ||
      q.metric == AskMetric.glucose ||
      q.metric == AskMetric.heartRate;

  AskResult run(AskQuery q) {
    final range = _periods.resolve(q.period);
    if (!Edition.medical && _isMedical(q)) {
      return UnsupportedResult(query: q, range: range);
    }
    switch (q.tool) {
      case AskTool.expenseTotal:
        return _moneyTotal(q, range, TransactionType.expense);
      case AskTool.incomeTotal:
        return _moneyTotal(q, range, TransactionType.income);
      case AskTool.transferTotal:
        return _transferTotal(q, range);
      case AskTool.cashflow:
        return _cashflow(q, range);
      case AskTool.expenseBreakdown:
        return _moneyBreakdown(q, range);
      case AskTool.transactions:
        return _transactions(q, range);
      case AskTool.averageExpense:
        return _moneyAverage(q, range);
      case AskTool.accountBalance:
        return _balance(q, range);
      case AskTool.timeTotal:
        return _timeTotal(q, range);
      case AskTool.timeBreakdown:
        return _timeBreakdown(q, range);
      case AskTool.timeEntries:
        return _timeEntries(q, range);
      case AskTool.averageTime:
        return _timeAverage(q, range);
      case AskTool.sleepStats:
        return _sleep(q, range);
      case AskTool.metricStats:
        return _metric(q, range);
      case AskTool.exerciseSummary:
        return _exercise(q, range);
      case AskTool.healthRecords:
        return _records(q, range);
      case AskTool.searchDocuments:
        return DocumentsResult(query: q, range: range, hits: data.documentHits);
      case AskTool.monthForecast:
        return _forecast(q, range);
      case AskTool.canAfford:
        return _afford(q, range);
      case AskTool.spendChange:
        return _change(q, range);
      case AskTool.itemSpend:
      case AskTool.itemPrice:
        return _item(q, range);
      case AskTool.budgetStatus:
        return _budgetStatus(q, range);
      case AskTool.goalProgress:
        return _goals(q, range);
      case AskTool.medicationAdherence:
        return _medicines(q, range);
      case AskTool.stepCount:
        return _steps(q, range);
      case AskTool.unsupported:
        return UnsupportedResult(query: q, range: range);
    }
  }

  // ------------------------------------------------------------------- names

  static String _norm(String s) => s.trim().toLowerCase();

  /// The user's categories the name stands for, or null when there is none.
  List<Category>? _categoriesNamed(String name, CategoryType type) {
    final all = data.categories.where((c) => c.type == type).toList();
    final key = _expenseKeys[name];
    final found = [
      for (final c in all)
        if ((c.name != null && _norm(c.name!) == _norm(name)) ||
            (key != null && c.systemKey == key))
          c,
    ];
    return found.isEmpty ? null : found;
  }

  List<ActivityCategory>? _activitiesNamed(String name) {
    final key = _activityKeys[name];
    final found = [
      for (final c in data.activities)
        if ((c.name != null && _norm(c.name!) == _norm(name)) ||
            (key != null && c.systemKey == key))
          c,
    ];
    return found.isEmpty ? null : found;
  }

  Account? _account(String key) {
    final k = _norm(key);
    for (final a in data.accounts) {
      if (_norm(a.name) == k) return a;
    }
    for (final a in data.accounts) {
      if (_norm(a.name).contains(k)) return a;
    }
    final type = k == 'cash'
        ? AccountType.cash
        : (k == 'bank' ? AccountType.bank : null);
    if (type != null) {
      final same = data.accounts
          .where((a) => a.type == type && !a.archived)
          .toList();
      if (same.length == 1) return same.single;
    }
    return null;
  }

  // ------------------------------------------------------------------- money

  /// The transactions of [type] in [range] that match the question, or the
  /// name that did not match.
  ({List<Transaction>? items, String? missing}) _filtered(
    AskQuery q,
    DayRange range,
    TransactionType type,
  ) {
    Set<String>? categoryIds;
    if (q.category != null) {
      final cats = _categoriesNamed(
        q.category!,
        type == TransactionType.income
            ? CategoryType.income
            : CategoryType.expense,
      );
      if (cats == null) return (items: null, missing: q.category);
      categoryIds = {for (final c in cats) c.id};
    }
    String? accountId;
    if (q.account != null) {
      final a = _account(q.account!);
      if (a == null) return (items: null, missing: q.account);
      accountId = a.id;
    }
    return (
      items: [
        for (final t in data.transactions)
          if (t.type == type &&
              range.contains(data.clock.dayOf(t.occurredAt)) &&
              (categoryIds == null ||
                  (t.categoryId != null &&
                      categoryIds.contains(t.categoryId))) &&
              (accountId == null || t.accountId == accountId))
            t,
      ],
      missing: null,
    );
  }

  AskResult _moneyTotal(AskQuery q, DayRange range, TransactionType type) {
    final f = _filtered(q, range, type);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    final sum = f.items!.fold<int>(0, (a, t) => a + t.amountMinor);
    int? other;
    DayRange? otherRange;
    if (q.compareTo != null) {
      otherRange = _periods.resolve(q.compareTo!);
      other = _filtered(
        q,
        otherRange,
        type,
      ).items!.fold<int>(0, (a, t) => a + t.amountMinor);
    }
    return MoneyTotal(
      query: q,
      range: range,
      amountMinor: sum,
      count: f.items!.length,
      compareMinor: other,
      compareRange: otherRange,
    );
  }

  AskResult _transferTotal(AskQuery q, DayRange range) {
    final items = [
      for (final t in data.transactions)
        if (t.isTransfer &&
            t.direction == TransferDirection.outgoing &&
            range.contains(data.clock.dayOf(t.occurredAt)))
          t,
    ];
    return MoneyTotal(
      query: q,
      range: range,
      amountMinor: items.fold(0, (a, t) => a + t.amountMinor),
      count: items.length,
    );
  }

  AskResult _cashflow(AskQuery q, DayRange range) {
    int sum(TransactionType type) => data.transactions
        .where(
          (t) =>
              t.type == type && range.contains(data.clock.dayOf(t.occurredAt)),
        )
        .fold(0, (a, t) => a + t.amountMinor);
    return CashflowResult(
      query: q,
      range: range,
      incomeMinor: sum(TransactionType.income),
      expenseMinor: sum(TransactionType.expense),
    );
  }

  AskResult _moneyBreakdown(AskQuery q, DayRange range) {
    final f = _filtered(q, range, TransactionType.expense);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    if (f.items!.isEmpty) return NoRecords(query: q, range: range);
    final group = q.groupBy ?? AskGroup.category;
    final totals = <Object, int>{};
    for (final t in f.items!) {
      final key = switch (group) {
        AskGroup.day => data.clock.dayOf(t.occurredAt),
        AskGroup.account => t.accountId,
        _ => t.categoryId ?? '',
      };
      totals[key] = (totals[key] ?? 0) + t.amountMinor;
    }
    final rows = <BreakdownRow>[];
    totals.forEach((key, value) {
      switch (key) {
        case final CalendarDay d:
          rows.add(BreakdownRow(label: d.toString(), value: value, day: d));
        case final String id when group == AskGroup.account:
          final a = data.accounts.where((x) => x.id == id).firstOrNull;
          rows.add(
            BreakdownRow(label: a?.name ?? id, value: value, account: a),
          );
        case final String id:
          final c = data.categories.where((x) => x.id == id).firstOrNull;
          rows.add(
            BreakdownRow(
              label: c?.name ?? c?.systemKey ?? id,
              value: value,
              category: c,
            ),
          );
      }
    });
    rows.sort((a, b) => b.value.compareTo(a.value));
    return BreakdownResult(query: q, range: range, rows: rows, isTime: false);
  }

  AskResult _transactions(AskQuery q, DayRange range) {
    final f = _filtered(q, range, TransactionType.expense);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    if (f.items!.isEmpty) return NoRecords(query: q, range: range);
    final list = [...f.items!];
    if (q.sort == AskSort.largest) {
      list.sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    } else {
      list.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    }
    return TransactionsResult(
      query: q,
      range: range,
      items: list.take(q.limit ?? 5).toList(),
      categories: {for (final c in data.categories) c.id: c},
    );
  }

  AskResult _moneyAverage(AskQuery q, DayRange range) {
    final f = _filtered(q, range, TransactionType.expense);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    if (f.items!.isEmpty) return NoRecords(query: q, range: range);
    final total = f.items!.fold<int>(0, (a, t) => a + t.amountMinor);
    final per = q.per ?? AskPer.day;
    final days = range.days;
    final avg = switch (per) {
      AskPer.day => total / days,
      AskPer.week => total * 7 / days,
      AskPer.month => total * 30 / days,
    };
    return MoneyAverage(
      query: q,
      range: range,
      averageMinor: avg.round(),
      per: per,
      count: f.items!.length,
    );
  }

  AskResult _balance(AskQuery q, DayRange range) {
    var accounts = data.accounts.where((a) => !a.archived).toList();
    if (q.account != null) {
      final a = _account(q.account!);
      if (a == null)
        return UnknownName(query: q, range: range, name: q.account!);
      accounts = [a];
    }
    final rows = [
      for (final a in accounts)
        (
          account: a,
          balanceMinor:
              a.openingBalanceMinor +
              data.transactions
                  .where((t) => t.accountId == a.id)
                  .fold<int>(0, (s, t) => s + t.balanceEffect),
        ),
    ];
    return rows.isEmpty
        ? NoRecords(query: q, range: range)
        : BalanceResult(query: q, range: range, rows: rows);
  }

  MonthForecast? _pace() => MonthForecast.of([
    for (final t in data.transactions)
      if (t.type == TransactionType.expense)
        (day: data.clock.dayOf(t.occurredAt), amountMinor: t.amountMinor),
  ], data.clock.today());

  /// Money in the accounts that are in use and in the user's currency.
  int _money() {
    var balance = 0;
    for (final a in data.accounts) {
      if (a.archived || a.currency.code != data.currency.code) continue;
      balance += a.openingBalanceMinor;
      for (final t in data.transactions) {
        if (t.accountId == a.id) balance += t.balanceEffect;
      }
    }
    return balance;
  }

  /// The monthly budget for all spending, if there is one.
  int? _monthBudget() => data.budgets
      .where(
        (b) =>
            b.isTotal &&
            b.period == BudgetPeriod.monthly &&
            b.currencyCode == data.currency.code,
      )
      .firstOrNull
      ?.amountMinor;

  /// How much of each budget is used in the month (or week) of the question.
  /// A budget does not count for periods that ended before it was set.
  AskResult _budgetStatus(AskQuery q, DayRange range) {
    final weekly =
        q.period.kind == AskPeriodKind.thisWeek ||
        q.period.kind == AskPeriodKind.lastWeek;
    final kind = weekly ? BudgetPeriod.weekly : BudgetPeriod.monthly;
    final span = BudgetPeriods.containing(
      kind,
      range.last,
      data.clock,
      weekStart: data.weekStart,
    );
    final days = DayRange(span.start, span.endExclusive.addDays(-1));
    Set<String>? only;
    if (q.category != null) {
      final cats = _categoriesNamed(q.category!, CategoryType.expense);
      if (cats == null) {
        return UnknownName(query: q, range: range, name: q.category!);
      }
      only = {for (final c in cats) c.id};
    }
    final lines = <BudgetLine>[];
    for (final b in data.budgets) {
      if (b.period != kind || b.currencyCode != data.currency.code) continue;
      if (b.startDay.compareTo(days.last) > 0) continue;
      if (only != null &&
          (b.categoryId == null || !only.contains(b.categoryId))) {
        continue;
      }
      var spent = 0;
      for (final t in data.transactions) {
        if (t.type != TransactionType.expense) continue;
        if (!days.contains(data.clock.dayOf(t.occurredAt))) continue;
        if (b.categoryId != null && t.categoryId != b.categoryId) continue;
        spent += t.amountMinor;
      }
      lines.add(
        BudgetLine(
          category: b.categoryId == null
              ? null
              : data.categories.where((c) => c.id == b.categoryId).firstOrNull,
          limitMinor: b.amountMinor,
          spentMinor: spent,
          percent: BudgetCalculator.percentOf(spent, b.amountMinor),
          level: BudgetCalculator.levelOf(spent, b.amountMinor),
        ),
      );
    }
    // The budget on everything first, then the others.
    lines.sort(
      (a, b) => (a.category == null ? 0 : 1) - (b.category == null ? 0 : 1),
    );
    return BudgetResult(query: q, range: days, lines: lines);
  }

  /// How each goal stands in its own day, week or month (the one that holds
  /// the question's last day, but never a day in the future).
  AskResult _goals(AskQuery q, DayRange range) {
    final today = data.clock.today();
    final day = range.last.compareTo(today) > 0 ? today : range.last;
    Set<String>? only;
    if (q.category != null) {
      final cats = _activitiesNamed(q.category!);
      if (cats == null) {
        return UnknownName(query: q, range: range, name: q.category!);
      }
      only = {for (final c in cats) c.id};
    }
    final currencyOf = {for (final a in data.accounts) a.id: a.currency.code};
    final lines = <GoalLine>[];
    for (final g in data.goals) {
      final isMoney = g.metric == GoalMetric.saving;
      if (q.module == 'money' && !isMoney) continue;
      if (q.module == 'time' && isMoney) continue;
      if (only != null &&
          (g.categoryId == null || !only.contains(g.categoryId))) {
        continue;
      }
      final span = GoalRules.rangeOf(
        g.period,
        day,
        data.clock,
        weekStart: data.weekStart,
      );
      if (g.startDay.compareTo(span.endExclusive.addDays(-1)) > 0) continue;
      final days = DayRange(span.start, span.endExclusive.addDays(-1));
      final int done;
      switch (g.metric) {
        case GoalMetric.saving:
          var sum = 0;
          for (final t in data.transactions) {
            if (currencyOf[t.accountId] != g.currencyCode) continue;
            if (!days.contains(data.clock.dayOf(t.occurredAt))) continue;
            if (t.type == TransactionType.income) sum += t.amountMinor;
            if (t.type == TransactionType.expense) sum -= t.amountMinor;
          }
          done = sum;
        case GoalMetric.timeLogged:
          done = GoalMath.minutesLogged([
            for (final e in data.timeEntries)
              if (days.contains(e.day)) e,
          ], categoryId: g.categoryId);
        case GoalMetric.sleep:
          done = GoalMath.minutesSlept(_health<SleepRecord>(days));
        case GoalMetric.exercise:
          done = GoalMath.minutesExercised(_health<ExerciseRecord>(days));
      }
      final status = GoalStatus(target: g.target, done: done);
      lines.add(
        GoalLine(
          metric: g.metric,
          period: g.period,
          activity: g.categoryId == null
              ? null
              : data.activities.where((a) => a.id == g.categoryId).firstOrNull,
          target: g.target,
          done: done,
          percent: status.percent,
          met: status.met,
          remaining: status.remaining,
        ),
      );
    }
    return GoalsResult(query: q, range: range, lines: lines);
  }

  DoseState _doseState(Dose d) => MedicineRules.stateOf(
    d,
    data.doseLogs,
    data.clock.momentAt(d.day, d.slot),
    data.clock.now(),
  );

  /// What the user's own medicine log says: today's doses, the next dose, or
  /// how regularly doses were taken over the period. Only records are read;
  /// nothing here says what to take.
  AskResult _medicines(AskQuery q, DayRange range) {
    if (data.medicines.isEmpty) {
      return MedicineDosesResult(query: q, range: range, doses: const []);
    }
    final today = data.clock.today();
    DoseLine line(Dose d) => DoseLine(
      name: d.medicine.name,
      dose: d.medicine.dose,
      day: d.day,
      slot: d.slot,
      state: _doseState(d),
    );
    if (q.context == 'today') {
      return MedicineDosesResult(
        query: q,
        range: DayRange(today, today),
        doses: [
          for (final d in MedicineRules.dosesOn(data.medicines, today)) line(d),
        ],
      );
    }
    if (q.context == 'next') {
      for (var i = 0; i <= 1; i++) {
        final day = today.addDays(i);
        for (final d in MedicineRules.dosesOn(data.medicines, day)) {
          final s = _doseState(d);
          if (s == DoseState.upcoming || s == DoseState.due) {
            return MedicineDosesResult(
              query: q,
              range: DayRange(today, today),
              doses: [line(d)],
              next: true,
            );
          }
        }
      }
      return MedicineDosesResult(
        query: q,
        range: DayRange(today, today),
        doses: const [],
        next: true,
      );
    }
    // Regularity: every dose planned on the days asked about, up to today,
    // whose time and grace have passed.
    // No need to look before the earliest medicine started.
    var earliest = data.medicines.first.startDay;
    for (final m in data.medicines) {
      if (m.startDay.compareTo(earliest) < 0) earliest = m.startDay;
    }
    final first = earliest.compareTo(range.first) > 0 ? earliest : range.first;
    final last = range.last.compareTo(today) > 0 ? today : range.last;
    final all = <DoseState>[];
    final per = <String, List<DoseState>>{};
    for (var day = first; day.compareTo(last) <= 0; day = day.addDays(1)) {
      for (final d in MedicineRules.dosesOn(data.medicines, day)) {
        final s = _doseState(d);
        all.add(s);
        (per[d.medicine.name] ??= []).add(s);
      }
    }
    final total = Adherence.of(all);
    if (total.counted == 0) return NoRecords(query: q, range: range);
    final rows = [
      for (final e in per.entries)
        MedicineStat(name: e.key, adherence: Adherence.of(e.value)),
    ]..removeWhere((r) => r.adherence.counted == 0);
    rows.sort((a, b) {
      final byMissed = b.adherence.missed.compareTo(a.adherence.missed);
      return byMissed != 0 ? byMissed : a.name.compareTo(b.name);
    });
    return MedicineAdherenceResult(
      query: q,
      range: range,
      total: total,
      rows: rows,
    );
  }

  int _stepsIn(StepLog log, DayRange r, CalendarDay today) {
    var sum = 0;
    final last = r.last.compareTo(today) > 0 ? today : r.last;
    for (var d = r.first; d.compareTo(last) <= 0; d = d.addDays(1)) {
      sum += log.on(d);
    }
    return sum;
  }

  /// Steps from the counter on this phone: the total, the daily average or
  /// the best day. Days with no count at all are not part of an average.
  AskResult _steps(AskQuery q, DayRange range) {
    final log = data.steps;
    if (log == null || log.days.isEmpty) {
      return StepsResult(query: q, range: range, hasData: false, goal: 0);
    }
    final today = data.clock.today();
    final last = range.last.compareTo(today) > 0 ? today : range.last;
    var total = 0, counted = 0;
    CalendarDay? best;
    var bestSteps = 0;
    for (var d = range.first; d.compareTo(last) <= 0; d = d.addDays(1)) {
      final n = log.on(d);
      if (n <= 0) continue;
      total += n;
      counted++;
      if (n > bestSteps) {
        bestSteps = n;
        best = d;
      }
    }
    int? other;
    DayRange? otherRange;
    if (q.compareTo != null) {
      otherRange = _periods.resolve(q.compareTo!);
      other = _stepsIn(log, otherRange, today);
    }
    return StepsResult(
      query: q,
      range: range,
      hasData: true,
      goal: log.goal,
      total: total,
      daysCounted: counted,
      bestDay: best,
      bestSteps: bestSteps,
      compareTotal: other,
      compareRange: otherRange,
    );
  }

  AskResult _forecast(AskQuery q, DayRange range) {
    final forecast = _pace();
    if (forecast == null) {
      return ForecastResult(query: q, range: range, forecast: null);
    }
    final balance = _money();
    return ForecastResult(
      query: q,
      range: range,
      forecast: forecast,
      // With no money on record, "what will be left" would be made up.
      leftMinor: balance > 0 ? balance - forecast.stillToSpendMinor : null,
      budgetMinor: _monthBudget(),
    );
  }

  AskResult _afford(AskQuery q, DayRange range) {
    final price = q.amount;
    final forecast = _pace();
    final budget = _monthBudget();
    return AffordResult(
      query: q,
      range: range,
      priceMinor: price == null
          ? null
          : (price * math.pow(10, data.currency.minorUnitDigits)).round(),
      balanceMinor: _money(),
      stillToSpendMinor: forecast?.stillToSpendMinor,
      budgetRoomMinor: budget == null || forecast == null
          ? null
          : budget - forecast.projectedMinor,
      usual: UsualMonth.of([
        for (final t in data.transactions)
          if (t.type == TransactionType.income ||
              t.type == TransactionType.expense)
            (
              day: data.clock.dayOf(t.occurredAt),
              incomeMinor: t.type == TransactionType.income ? t.amountMinor : 0,
              expenseMinor: t.type == TransactionType.expense
                  ? t.amountMinor
                  : 0,
            ),
      ], data.clock.today()),
    );
  }

  AskResult _item(AskQuery q, DayRange range) {
    final item = q.item;
    final newestFirst = [...data.transactions]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    final bought = [
      if (item != null)
        for (final t in newestFirst)
          if (range.contains(data.clock.dayOf(t.occurredAt)))
            for (final p in Purchases.matching(t, item))
              (day: data.clock.dayOf(t.occurredAt), purchase: p),
    ];
    return ItemResult(
      query: q,
      range: range,
      totalMinor: bought.fold(0, (sum, b) => sum + b.purchase.amountMinor!),
      bought: bought,
    );
  }

  /// The period before [range]: the month or year before for calendar
  /// periods, else as many days.
  CalendarDay _startBefore(AskPeriodKind kind, DayRange range) {
    final s = range.first;
    final DateTime before;
    switch (kind) {
      case AskPeriodKind.thisMonth:
      case AskPeriodKind.lastMonth:
        before = DateTime.utc(s.year, s.month - 1);
      case AskPeriodKind.thisWeek:
      case AskPeriodKind.lastWeek:
        return s.addDays(-7);
      case AskPeriodKind.thisYear:
      case AskPeriodKind.lastYear:
        before = DateTime.utc(s.year - 1);
      default:
        return s.addDays(-range.days);
    }
    return CalendarDay(before.year, before.month, before.day);
  }

  AskResult _change(AskQuery q, DayRange range) {
    final today = data.clock.today();
    final partial =
        range.first.compareTo(today) <= 0 && range.last.compareTo(today) >= 0;
    final end = partial ? today : range.last;
    final start = _startBefore(q.period.kind, range);
    final lastBefore = range.first.addDays(-1);
    var endBefore = lastBefore;
    if (partial) {
      final sameDay = start.addDays(
        end.wallStart.difference(range.first.wallStart).inDays,
      );
      if (sameDay.compareTo(lastBefore) < 0) endBefore = sameDay;
    }
    final now = _filtered(
      q,
      DayRange(range.first, end),
      TransactionType.expense,
    );
    if (now.items == null) {
      return UnknownName(query: q, range: range, name: now.missing!);
    }
    final before = _filtered(
      q,
      DayRange(start, endBefore),
      TransactionType.expense,
    ).items!;

    Map<String?, int> byCategory(List<Transaction> items) {
      final out = <String?, int>{};
      for (final t in items) {
        out[t.categoryId] = (out[t.categoryId] ?? 0) + t.amountMinor;
      }
      return out;
    }

    int total(List<Transaction> items) =>
        items.fold(0, (a, t) => a + t.amountMinor);
    final a = byCategory(now.items!);
    final b = byCategory(before);
    final difference = total(now.items!) - total(before);
    final rows =
        [
          for (final id in {...a.keys, ...b.keys})
            if (((a[id] ?? 0) - (b[id] ?? 0)) * difference > 0)
              (
                category: data.categories.where((c) => c.id == id).firstOrNull,
                nowMinor: a[id] ?? 0,
                beforeMinor: b[id] ?? 0,
              ),
        ]..sort(
          (x, y) => (y.nowMinor - y.beforeMinor).abs().compareTo(
            (x.nowMinor - x.beforeMinor).abs(),
          ),
        );
    final biggest = [...now.items!]
      ..sort((x, y) => y.amountMinor.compareTo(x.amountMinor));
    return ChangeResult(
      query: q,
      range: range,
      nowMinor: total(now.items!),
      beforeMinor: total(before),
      partial: partial,
      rows: rows.take(3).toList(),
      biggest: biggest.firstOrNull,
    );
  }

  // -------------------------------------------------------------------- time

  ({List<TimeEntry>? items, String? missing}) _entries(
    AskQuery q,
    DayRange range,
  ) {
    Set<String>? ids;
    if (q.category != null) {
      final cats = _activitiesNamed(q.category!);
      if (cats == null) return (items: null, missing: q.category);
      ids = {for (final c in cats) c.id};
    }
    bool weekend(CalendarDay d) =>
        d.weekday == DateTime.friday || d.weekday == DateTime.saturday;
    return (
      items: [
        for (final e in data.timeEntries)
          if (range.contains(e.day) &&
              (ids == null || ids.contains(e.categoryId)) &&
              (q.topic == null ||
                  e.topic.toLowerCase() == q.topic!.toLowerCase()) &&
              (!q.weekendOnly || weekend(e.day)))
            e,
      ],
      missing: null,
    );
  }

  AskResult _timeTotal(AskQuery q, DayRange range) {
    final f = _entries(q, range);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    int? other;
    DayRange? otherRange;
    if (q.compareTo != null) {
      otherRange = _periods.resolve(q.compareTo!);
      other = _entries(
        q,
        otherRange,
      ).items!.fold<int>(0, (a, e) => a + e.minutes);
    }
    return TimeTotal(
      query: q,
      range: range,
      minutes: f.items!.fold(0, (a, e) => a + e.minutes),
      count: f.items!.length,
      compareMinutes: other,
      compareRange: otherRange,
    );
  }

  AskResult _timeBreakdown(AskQuery q, DayRange range) {
    final f = _entries(q, range);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    if (f.items!.isEmpty) return NoRecords(query: q, range: range);
    final group = q.groupBy ?? AskGroup.category;
    final totals = <Object, int>{};
    for (final e in f.items!) {
      final key = switch (group) {
        AskGroup.day => e.day,
        AskGroup.topic => e.topic.isEmpty ? '' : e.topic,
        _ => e.categoryId,
      };
      totals[key] = (totals[key] ?? 0) + e.minutes;
    }
    final rows = <BreakdownRow>[];
    totals.forEach((key, value) {
      switch (key) {
        case final CalendarDay d:
          rows.add(BreakdownRow(label: d.toString(), value: value, day: d));
        case final String s when group == AskGroup.topic:
          rows.add(BreakdownRow(label: s, value: value));
        case final String id:
          final a = data.activities.where((x) => x.id == id).firstOrNull;
          rows.add(
            BreakdownRow(
              label: a?.name ?? a?.systemKey ?? id,
              value: value,
              activity: a,
              parts: _topicsOf(f.items!.where((e) => e.categoryId == id)),
            ),
          );
      }
    });
    rows.sort((a, b) => b.value.compareTo(a.value));
    return BreakdownResult(query: q, range: range, rows: rows, isTime: true);
  }

  /// Minutes by topic, largest first; time without a topic has an empty label.
  /// Nothing when no entry has a topic.
  List<BreakdownRow> _topicsOf(Iterable<TimeEntry> entries) {
    final totals = <String, int>{};
    for (final e in entries) {
      totals[e.topic] = (totals[e.topic] ?? 0) + e.minutes;
    }
    if (totals.keys.every((t) => t.isEmpty)) return const [];
    return [
      for (final t in totals.entries)
        BreakdownRow(label: t.key, value: t.value),
    ]..sort((a, b) => b.value.compareTo(a.value));
  }

  AskResult _timeEntries(AskQuery q, DayRange range) {
    final f = _entries(q, range);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    if (f.items!.isEmpty) return NoRecords(query: q, range: range);
    final list = [...f.items!];
    if (q.sort == AskSort.longest) {
      list.sort((a, b) => b.minutes.compareTo(a.minutes));
    } else {
      list.sort((a, b) => b.day.compareTo(a.day));
    }
    return TimeEntriesResult(
      query: q,
      range: range,
      entries: list.take(q.limit ?? 5).toList(),
      activities: {for (final a in data.activities) a.id: a},
    );
  }

  AskResult _timeAverage(AskQuery q, DayRange range) {
    final f = _entries(q, range);
    if (f.items == null)
      return UnknownName(query: q, range: range, name: f.missing!);
    if (f.items!.isEmpty) return NoRecords(query: q, range: range);
    final total = f.items!.fold<int>(0, (a, e) => a + e.minutes);
    final per = q.per ?? AskPer.day;
    final days = range.days;
    final avg = switch (per) {
      AskPer.day => total / days,
      AskPer.week => total * 7 / days,
      AskPer.month => total * 30 / days,
    };
    return TimeAverage(
      query: q,
      range: range,
      averageMinutes: avg.round(),
      per: per,
      count: f.items!.length,
    );
  }

  // ------------------------------------------------------------------ health

  List<T> _health<T extends HealthRecord>(DayRange range) => [
    for (final r in data.health)
      if (r is T &&
          Edition.allows(r.kind) &&
          range.contains(data.clock.dayOf(r.recordedAt)))
        r,
  ]..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

  AskResult _sleep(AskQuery q, DayRange range) {
    final nights = _health<SleepRecord>(range);
    if (nights.isEmpty) return NoRecords(query: q, range: range);
    final minutes = nights.map((n) => n.minutes).toList();
    final total = minutes.fold<int>(0, (a, b) => a + b);
    switch (q.agg ?? AskAgg.total) {
      case AskAgg.avg:
        return SleepResult(
          query: q,
          range: range,
          minutes: (total / nights.length).round(),
          nights: nights.length,
        );
      case AskAgg.min:
        var shortest = nights.first;
        for (final n in nights) {
          if (n.minutes < shortest.minutes) shortest = n;
        }
        return SleepResult(
          query: q,
          range: range,
          minutes: shortest.minutes,
          nights: nights.length,
          night: data.clock.dayOf(shortest.endAt),
        );
      default:
        return SleepResult(
          query: q,
          range: range,
          minutes: total,
          nights: nights.length,
        );
    }
  }

  AskResult _metric(AskQuery q, DayRange range) {
    final metric = q.metric ?? AskMetric.weight;
    final agg = q.agg ?? AskAgg.latest;
    switch (metric) {
      case AskMetric.bp:
        final list = _health<BpRecord>(range);
        if (list.isEmpty) return NoRecords(query: q, range: range);
        return _bpStat(q, range, list, agg);
      case AskMetric.glucose:
        var list = _health<GlucoseRecord>(range);
        if (q.context == 'fasting')
          list = [
            for (final g in list)
              if (g.context == GlucoseContext.fasting) g,
          ];
        if (list.isEmpty) return NoRecords(query: q, range: range);
        final unit = list.last.unit;
        double conv(GlucoseRecord g) {
          final v = g.valueX100 / 100;
          if (g.unit == unit) return v;
          return unit == GlucoseUnit.mmol ? v / 18 : v * 18;
        }
        return _numberStat(q, range, metric, agg, [
          for (final g in list) (g.recordedAt, conv(g)),
        ], unit == GlucoseUnit.mmol ? 'mmol/L' : 'mg/dL');
      case AskMetric.weight:
        final list = [
          for (final m in _health<MetricRecord>(range))
            if (m.metric == HealthKind.weight) m,
        ];
        if (list.isEmpty) return NoRecords(query: q, range: range);
        return _numberStat(q, range, metric, agg, [
          for (final m in list) (m.recordedAt, m.valueX100 / 100),
        ], 'kg');
      case AskMetric.heartRate:
        final list = [
          for (final m in _health<MetricRecord>(range))
            if (m.metric == HealthKind.heartRate) m,
        ];
        if (list.isEmpty) return NoRecords(query: q, range: range);
        return _numberStat(q, range, metric, agg, [
          for (final m in list) (m.recordedAt, m.valueX100 / 100),
        ], 'bpm');
      default:
        return UnsupportedResult(query: q, range: range);
    }
  }

  AskResult _numberStat(
    AskQuery q,
    DayRange range,
    AskMetric metric,
    AskAgg agg,
    List<(DateTime, double)> points,
    String unit,
  ) {
    final values = [for (final p in points) p.$2];
    double value;
    double? change;
    switch (agg) {
      case AskAgg.avg:
        value = values.fold(0.0, (a, b) => a + b) / values.length;
      case AskAgg.min:
        value = values.reduce((a, b) => a < b ? a : b);
      case AskAgg.max:
        value = values.reduce((a, b) => a > b ? a : b);
      case AskAgg.count:
        value = values.length.toDouble();
      case AskAgg.trend:
        change = values.last - values.first;
        value = values.last;
      default:
        value = values.last;
    }
    return StatResult(
      query: q,
      range: range,
      metric: metric,
      agg: agg,
      value: value,
      count: values.length,
      unit: unit,
      latestAt: points.last.$1,
      change: change,
    );
  }

  AskResult _bpStat(
    AskQuery q,
    DayRange range,
    List<BpRecord> list,
    AskAgg agg,
  ) {
    double mean(Iterable<int> v) => v.fold(0, (a, b) => a + b) / v.length;
    BpRecord pick(bool Function(BpRecord a, BpRecord b) better) {
      var best = list.first;
      for (final r in list) {
        if (better(r, best)) best = r;
      }
      return best;
    }

    final last = list.last;
    switch (agg) {
      case AskAgg.avg:
        return StatResult(
          query: q,
          range: range,
          metric: AskMetric.bp,
          agg: agg,
          value: mean(list.map((r) => r.systolic)),
          second: mean(list.map((r) => r.diastolic)),
          count: list.length,
          unit: 'mmHg',
          latestAt: last.recordedAt,
        );
      case AskAgg.max:
        final r = pick((a, b) => a.systolic > b.systolic);
        return StatResult(
          query: q,
          range: range,
          metric: AskMetric.bp,
          agg: agg,
          value: r.systolic.toDouble(),
          second: r.diastolic.toDouble(),
          count: list.length,
          unit: 'mmHg',
          latestAt: r.recordedAt,
        );
      case AskAgg.min:
        final r = pick((a, b) => a.systolic < b.systolic);
        return StatResult(
          query: q,
          range: range,
          metric: AskMetric.bp,
          agg: agg,
          value: r.systolic.toDouble(),
          second: r.diastolic.toDouble(),
          count: list.length,
          unit: 'mmHg',
          latestAt: r.recordedAt,
        );
      case AskAgg.count:
        return StatResult(
          query: q,
          range: range,
          metric: AskMetric.bp,
          agg: agg,
          value: list.length.toDouble(),
          count: list.length,
          latestAt: last.recordedAt,
        );
      case AskAgg.trend:
        return StatResult(
          query: q,
          range: range,
          metric: AskMetric.bp,
          agg: agg,
          value: last.systolic.toDouble(),
          second: last.diastolic.toDouble(),
          count: list.length,
          unit: 'mmHg',
          latestAt: last.recordedAt,
          change: (last.systolic - list.first.systolic).toDouble(),
        );
      default:
        return StatResult(
          query: q,
          range: range,
          metric: AskMetric.bp,
          agg: agg,
          value: last.systolic.toDouble(),
          second: last.diastolic.toDouble(),
          count: list.length,
          unit: 'mmHg',
          latestAt: last.recordedAt,
        );
    }
  }

  AskResult _exercise(AskQuery q, DayRange range) {
    final list = _health<ExerciseRecord>(range);
    if (list.isEmpty) return NoRecords(query: q, range: range);
    if (q.metric == AskMetric.calories)
      return UnsupportedResult(query: q, range: range);
    final days = {for (final r in list) data.clock.dayOf(r.recordedAt)};
    return ExerciseResult(
      query: q,
      range: range,
      minutes: list.fold(0, (a, r) => a + r.minutes),
      activeDays: days.length,
      distanceKm: list.fold(0, (a, r) => a + (r.distanceX100 ?? 0)) / 100,
    );
  }

  AskResult _records(AskQuery q, DayRange range) {
    final kind = switch (q.metric) {
      AskMetric.bp => HealthKind.bp,
      AskMetric.glucose => HealthKind.glucose,
      AskMetric.weight => HealthKind.weight,
      _ => null,
    };
    if (kind == null) return UnsupportedResult(query: q, range: range);
    final list = [
      for (final r in data.health)
        if (r.kind == kind && range.contains(data.clock.dayOf(r.recordedAt))) r,
    ]..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    if (list.isEmpty) return NoRecords(query: q, range: range);
    return HealthRecordsResult(
      query: q,
      range: range,
      records: list.take(q.limit ?? 20).toList(),
    );
  }
}
