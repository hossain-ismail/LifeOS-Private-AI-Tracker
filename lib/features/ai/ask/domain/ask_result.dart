import 'usual_month.dart';
import '../../../../shared/time/user_clock.dart';
import '../../../finance/domain/account.dart';
import '../../../finance/domain/budget_status.dart';
import '../../../finance/domain/category.dart';
import '../../../goals/domain/goal.dart';
import '../../../finance/domain/transaction.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/domain/medicine_rules.dart';
import '../../../time/domain/time_entry.dart';
import '../../../documents/domain/document.dart';
import 'ask_period.dart';
import 'ask_query.dart';
import 'month_forecast.dart';
import 'purchases.dart';

/// What running a question on the user's data gave. Every number in here was
/// computed by Dart from the user's own records.
sealed class AskResult {
  const AskResult({required this.query, required this.range});

  final AskQuery query;
  final DayRange range;
}

/// A total of money (expenses, incomes or transfers) in a period.
class MoneyTotal extends AskResult {
  const MoneyTotal({
    required super.query,
    required super.range,
    required this.amountMinor,
    required this.count,
    this.compareMinor,
    this.compareRange,
  });

  final int amountMinor;
  final int count;
  final int? compareMinor;
  final DayRange? compareRange;
}

/// An average per day (or week, month) of money.
class MoneyAverage extends AskResult {
  const MoneyAverage({
    required super.query,
    required super.range,
    required this.averageMinor,
    required this.per,
    required this.count,
  });

  final int averageMinor;
  final AskPer per;
  final int count;
}

class CashflowResult extends AskResult {
  const CashflowResult({
    required super.query,
    required super.range,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final int incomeMinor;
  final int expenseMinor;
  int get netMinor => incomeMinor - expenseMinor;

  /// Whole percent of the income that was spent; null with no income.
  int? get spentPercent =>
      incomeMinor <= 0 ? null : (expenseMinor * 100 / incomeMinor).round();
}

class BreakdownRow {
  const BreakdownRow({
    required this.label,
    required this.value,
    this.category,
    this.account,
    this.day,
    this.activity,
    this.parts = const [],
  });

  final String label;

  /// Minor units for money, minutes for time.
  final int value;
  final Category? category;
  final Account? account;
  final CalendarDay? day;
  final ActivityCategory? activity;

  /// What this row is made of: the topics of an activity, largest first.
  /// Empty when no topic was ever written.
  final List<BreakdownRow> parts;
}

/// Money or time grouped by category, account, day or topic, biggest first.
class BreakdownResult extends AskResult {
  const BreakdownResult({
    required super.query,
    required super.range,
    required this.rows,
    required this.isTime,
  });

  final List<BreakdownRow> rows;
  final bool isTime;
  int get total => rows.fold(0, (a, r) => a + r.value);
}

class TransactionsResult extends AskResult {
  const TransactionsResult({
    required super.query,
    required super.range,
    required this.items,
    required this.categories,
  });

  final List<Transaction> items;
  final Map<String, Category> categories;
}

class BalanceResult extends AskResult {
  const BalanceResult({
    required super.query,
    required super.range,
    required this.rows,
  });

  final List<({Account account, int balanceMinor})> rows;
}

class TimeTotal extends AskResult {
  const TimeTotal({
    required super.query,
    required super.range,
    required this.minutes,
    required this.count,
    this.compareMinutes,
    this.compareRange,
  });

  final int minutes;
  final int count;
  final int? compareMinutes;
  final DayRange? compareRange;
}

class TimeAverage extends AskResult {
  const TimeAverage({
    required super.query,
    required super.range,
    required this.averageMinutes,
    required this.per,
    required this.count,
  });

  final int averageMinutes;
  final AskPer per;
  final int count;
}

class TimeEntriesResult extends AskResult {
  const TimeEntriesResult({
    required super.query,
    required super.range,
    required this.entries,
    required this.activities,
  });

  final List<TimeEntry> entries;
  final Map<String, ActivityCategory> activities;
}

class SleepResult extends AskResult {
  const SleepResult({
    required super.query,
    required super.range,
    required this.minutes,
    required this.nights,
    this.night,
  });

  /// Total, average per night or the shortest night, by [AskQuery.agg].
  final int minutes;
  final int nights;

  /// The day of the shortest night.
  final CalendarDay? night;
}

/// A measurement summary: blood pressure (two numbers), sugar, weight...
class StatResult extends AskResult {
  const StatResult({
    required super.query,
    required super.range,
    required this.metric,
    required this.agg,
    required this.value,
    this.second,
    required this.count,
    this.unit,
    this.latestAt,
    this.change,
  });

  final AskMetric metric;
  final AskAgg agg;

  /// The number (systolic for blood pressure).
  final double value;

  /// The diastolic number for blood pressure.
  final double? second;
  final int count;
  final String? unit;
  final DateTime? latestAt;

  /// For a trend: the last reading minus the first.
  final double? change;
}

class ExerciseResult extends AskResult {
  const ExerciseResult({
    required super.query,
    required super.range,
    required this.minutes,
    required this.activeDays,
    required this.distanceKm,
  });

  final int minutes;
  final int activeDays;
  final double distanceKm;
}

class HealthRecordsResult extends AskResult {
  const HealthRecordsResult({
    required super.query,
    required super.range,
    required this.records,
  });

  final List<HealthRecord> records;
}

/// One budget and how much of it is used.
class BudgetLine {
  const BudgetLine({
    required this.category,
    required this.limitMinor,
    required this.spentMinor,
    required this.percent,
    required this.level,
  });

  /// The category it limits, or null for the budget on all spending.
  final Category? category;
  final int limitMinor;
  final int spentMinor;
  final int percent;
  final BudgetLevel level;

  int get remainingMinor => limitMinor - spentMinor;
}

/// Steps counted on this phone in a period.
class StepsResult extends AskResult {
  const StepsResult({
    required super.query,
    required super.range,
    required this.hasData,
    required this.goal,
    this.total = 0,
    this.daysCounted = 0,
    this.bestDay,
    this.bestSteps = 0,
    this.compareTotal,
    this.compareRange,
  });

  /// False until steps have been counted at least once.
  final bool hasData;

  /// The daily goal the user set.
  final int goal;
  final int total;

  /// Days in the period that have a count.
  final int daysCounted;
  final CalendarDay? bestDay;
  final int bestSteps;
  final int? compareTotal;
  final DayRange? compareRange;
}

/// One dose and how it stands.
class DoseLine {
  const DoseLine({
    required this.name,
    required this.dose,
    required this.day,
    required this.slot,
    required this.state,
  });

  final String name;

  /// What to take, in the user's own words; may be empty.
  final String dose;
  final CalendarDay day;

  /// Minutes since midnight.
  final int slot;
  final DoseState state;
}

/// Today's doses, or the next one ([next]). Empty [doses] with no medicines
/// at all, or nothing planned.
class MedicineDosesResult extends AskResult {
  const MedicineDosesResult({
    required super.query,
    required super.range,
    required this.doses,
    this.next = false,
  });

  final List<DoseLine> doses;
  final bool next;
}

class MedicineStat {
  const MedicineStat({required this.name, required this.adherence});

  final String name;
  final Adherence adherence;
}

/// How regularly doses were taken in the period, and for each medicine.
class MedicineAdherenceResult extends AskResult {
  const MedicineAdherenceResult({
    required super.query,
    required super.range,
    required this.total,
    required this.rows,
  });

  final Adherence total;

  /// Most missed first.
  final List<MedicineStat> rows;
}

/// One goal and how far along it is in its current day, week or month.
class GoalLine {
  const GoalLine({
    required this.metric,
    required this.period,
    required this.activity,
    required this.target,
    required this.done,
    required this.percent,
    required this.met,
    required this.remaining,
  });

  final GoalMetric metric;
  final GoalPeriod period;

  /// The time category a goal counts, or null for all of them.
  final ActivityCategory? activity;

  /// Money in small units for saving, minutes for everything else.
  final int target;
  final int done;
  final int percent;
  final bool met;
  final int remaining;
}

/// Where the goals stand.
class GoalsResult extends AskResult {
  const GoalsResult({
    required super.query,
    required super.range,
    required this.lines,
  });

  /// Empty when no goal of the asked kind is set.
  final List<GoalLine> lines;
}

/// Where the budgets stand in the month (or week) of the question.
class BudgetResult extends AskResult {
  const BudgetResult({
    required super.query,
    required super.range,
    required this.lines,
  });

  /// Empty when the user has set no budget that applies.
  final List<BudgetLine> lines;
}

/// Where this month is heading.
class ForecastResult extends AskResult {
  const ForecastResult({
    required super.query,
    required super.range,
    required this.forecast,
    this.leftMinor,
    this.budgetMinor,
  });

  /// Null when there are not enough records yet.
  final MonthForecast? forecast;

  /// Money in the accounts at month end, or null with no balance to go by.
  final int? leftMinor;

  /// The monthly budget for all spending, or null when there is none.
  final int? budgetMinor;
}

/// Whether a price fits, from the balances and the usual spending.
class AffordResult extends AskResult {
  const AffordResult({
    required super.query,
    required super.range,
    required this.priceMinor,
    required this.balanceMinor,
    this.stillToSpendMinor,
    this.budgetRoomMinor,
    this.usual,
  });

  /// Null when the question named no price.
  final int? priceMinor;

  /// Money in the accounts now.
  final int balanceMinor;

  /// What the usual spending will still take this month; null when there are
  /// too few records to know.
  final int? stillToSpendMinor;

  /// What the monthly budget still allows after the usual spending; null
  /// without a budget or a pace.
  final int? budgetRoomMinor;

  /// What a usual month brings in and leaves; null with no income on record.
  final UsualMonth? usual;
}

/// What was spent on one thing, or what it cost each time.
class ItemResult extends AskResult {
  const ItemResult({
    required super.query,
    required super.range,
    required this.totalMinor,
    required this.bought,
  });

  final int totalMinor;

  /// The purchases, newest first.
  final List<({CalendarDay day, Purchase purchase})> bought;
}

/// How spending differs from the period before, and in which categories.
class ChangeResult extends AskResult {
  const ChangeResult({
    required super.query,
    required super.range,
    required this.nowMinor,
    required this.beforeMinor,
    required this.partial,
    required this.rows,
    this.biggest,
  });

  final int nowMinor;
  final int beforeMinor;

  /// The period is still running, so only the same number of days is compared.
  final bool partial;

  /// The categories that moved the same way as the total, biggest first.
  final List<({Category? category, int nowMinor, int beforeMinor})> rows;

  /// The largest single expense of the period.
  final Transaction? biggest;
}

/// Nothing is recorded for what was asked.
class NoRecords extends AskResult {
  const NoRecords({required super.query, required super.range});
}

/// A category or account was named that the user does not have.
class UnknownName extends AskResult {
  const UnknownName({
    required super.query,
    required super.range,
    required this.name,
  });

  final String name;
}

/// Asked about, but the app keeps no such data or cannot answer it yet.
class UnsupportedResult extends AskResult {
  const UnsupportedResult({required super.query, required super.range});
}

/// What the user's own documents say about the question. The passages are the
/// user's words, copied; with no hits the answer says nothing was found.
class DocumentsResult extends AskResult {
  const DocumentsResult({
    required super.query,
    required super.range,
    required this.hits,
  });

  final List<DocumentHit> hits;
}
