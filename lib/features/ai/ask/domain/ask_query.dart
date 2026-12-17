import 'ask_period.dart';

/// The only things Ask can do. A question becomes one of these, with
/// parameters; Dart runs it against the user's own data.
enum AskTool {
  expenseTotal('get_expense_total'),
  incomeTotal('get_income_total'),
  cashflow('get_cashflow'),
  expenseBreakdown('get_expense_breakdown'),
  transactions('get_transactions'),
  averageExpense('get_average_expense'),
  budgetStatus('get_budget_status'),
  accountBalance('get_account_balance'),
  transferTotal('get_transfer_total'),
  timeTotal('get_time_total'),
  timeBreakdown('get_time_breakdown'),
  timeEntries('get_time_entries'),
  averageTime('get_average_time'),
  goalProgress('get_goal_progress'),
  sleepStats('get_sleep_stats'),
  metricStats('get_metric_stats'),
  exerciseSummary('get_exercise_summary'),
  medicationAdherence('get_medication_adherence'),

  /// Steps counted on this phone.
  stepCount('get_step_count'),

  /// Where this month's spending is heading.
  monthForecast('get_month_forecast'),

  /// "Can I afford this?"
  canAfford('get_can_afford'),

  /// Spent on one thing the user bought ("on rickshaw").
  itemSpend('get_item_spend'),

  /// What one thing cost before.
  itemPrice('get_item_price'),

  /// Why spending differs from the period before.
  spendChange('get_spend_change'),
  healthRecords('get_health_records'),

  /// Look in the documents the user saved (prescriptions, reports, notes).
  searchDocuments('search_documents'),

  /// Asked about, but the app keeps no such data (steps, calories...).
  unsupported('unsupported');

  const AskTool(this.planName);

  /// The name used in the plan's test questions.
  final String planName;

  static AskTool? byPlanName(String name) {
    for (final t in values) {
      if (t.planName == name) return t;
    }
    return null;
  }
}

enum AskGroup { category, account, day, topic }

enum AskAgg {
  total,
  avg,
  latest,
  min,
  max,
  trend,
  count,
  countBelow,
  avgBedtime,
}

enum AskMetric {
  bp,
  glucose,
  weight,
  bmi,
  heartRate,
  water,
  calories,
  duration,
  distance,
  steps,
}

enum AskSort { latest, largest, longest }

enum AskPer { day, week, month }

/// One question, understood. Nothing here is a number from the data.
class AskQuery {
  const AskQuery({
    required this.tool,
    this.period = AskPeriod.thisMonth,
    this.compareTo,
    this.category,
    this.account,
    this.toAccount,
    this.topic,
    this.medicine,
    this.groupBy,
    this.sort,
    this.limit,
    this.per,
    this.agg,
    this.metric,
    this.context,
    this.thresholdMinutes,
    this.weekendOnly = false,
    this.module,
    this.amount,
    this.item,
  });

  final AskTool tool;
  final AskPeriod period;

  /// The period to compare with ("than last month").
  final AskPeriod? compareTo;

  /// Names as the user said them; matched to the user's own data later.
  final String? category;
  final String? account;
  final String? toAccount;
  final String? topic;
  final String? medicine;
  final AskGroup? groupBy;
  final AskSort? sort;
  final int? limit;
  final AskPer? per;
  final AskAgg? agg;
  final AskMetric? metric;

  /// For glucose: "fasting".
  final String? context;
  final int? thresholdMinutes;
  final bool weekendOnly;

  /// For goals: "time", "money", "health".
  final String? module;

  /// The price asked about, in whole money units ("can I afford 3000?").
  final double? amount;

  /// A thing from the user's own purchase notes.
  final String? item;

  AskQuery copyWith({
    AskPeriod? period,
    AskPeriod? compareTo,
    String? category,
    String? account,
  }) => AskQuery(
    tool: tool,
    period: period ?? this.period,
    compareTo: compareTo ?? this.compareTo,
    category: category ?? this.category,
    account: account ?? this.account,
    toAccount: toAccount,
    topic: topic,
    medicine: medicine,
    groupBy: groupBy,
    sort: sort,
    limit: limit,
    per: per,
    agg: agg,
    metric: metric,
    context: context,
    thresholdMinutes: thresholdMinutes,
    weekendOnly: weekendOnly,
    module: module,
    amount: amount,
    item: item,
  );

  @override
  String toString() =>
      'AskQuery(${tool.planName}, $period'
      '${category == null ? '' : ', category: $category'}'
      '${account == null ? '' : ', account: $account'}'
      '${item == null ? '' : ', item: $item'}'
      '${groupBy == null ? '' : ', group: ${groupBy!.name}'}'
      '${agg == null ? '' : ', agg: ${agg!.name}'}'
      '${metric == null ? '' : ', metric: ${metric!.name}'}'
      '${compareTo == null ? '' : ', compare: $compareTo'})';
}
