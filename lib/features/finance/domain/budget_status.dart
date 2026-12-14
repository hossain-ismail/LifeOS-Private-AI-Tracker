import 'budget.dart';
import '../../../shared/time/user_clock.dart';

/// How close spending is to the limit.
enum BudgetLevel {
  /// Under 80% of the limit.
  ok,

  /// 80% or more: nearly used up.
  warning,

  /// 100% or more: the limit is reached or passed.
  over,
}

/// Where a budget stands in a period.
class BudgetStatus {
  const BudgetStatus({
    required this.budget,
    required this.range,
    required this.spentMinor,
    required this.level,
    required this.percent,
    required this.projectedMinor,
    required this.daysElapsed,
  });

  final Budget budget;
  final PeriodRange range;

  /// Spent in the period, in small units.
  final int spentMinor;
  final BudgetLevel level;

  /// Spent as a whole percent of the limit, rounded down (79.99% is 79).
  final int percent;

  /// About what the period will cost at the pace so far, or null when it is
  /// too early to say or the period is not the current one.
  final int? projectedMinor;
  final int daysElapsed;

  int get limitMinor => budget.amountMinor;

  /// What is left; negative when the limit has been passed.
  int get remainingMinor => limitMinor - spentMinor;
}

abstract class BudgetCalculator {
  /// The warning starts at this percent of the limit, the limit itself at 100.
  static const int warningPercent = 80;
  static const int overPercent = 100;

  /// A pace is not shown before this many days of the period have passed: a
  /// single big purchase on the first day would predict nonsense.
  static const int minDaysForPace = 3;

  /// The level for [spent] against [limit]. Whole-number arithmetic only, so
  /// exactly 80% counts as 80% and 79.99% does not.
  static BudgetLevel levelOf(int spent, int limit) {
    if (limit <= 0) return BudgetLevel.ok;
    if (spent * 100 >= limit * overPercent) return BudgetLevel.over;
    if (spent * 100 >= limit * warningPercent) return BudgetLevel.warning;
    return BudgetLevel.ok;
  }

  /// Whole percent of the limit, rounded down. Zero for a zero limit.
  static int percentOf(int spent, int limit) =>
      limit <= 0 ? 0 : spent * 100 ~/ limit;

  static BudgetStatus status(
    Budget budget,
    int spentMinor,
    PeriodRange range,
    CalendarDay today,
  ) {
    final elapsed = range.daysElapsed(today);
    final current = range.contains(today);
    int? projected;
    if (current && elapsed >= minDaysForPace && range.totalDays > elapsed) {
      projected = (spentMinor * range.totalDays + elapsed ~/ 2) ~/ elapsed;
    }
    return BudgetStatus(
      budget: budget,
      range: range,
      spentMinor: spentMinor,
      level: levelOf(spentMinor, budget.amountMinor),
      percent: percentOf(spentMinor, budget.amountMinor),
      projectedMinor: projected,
      daysElapsed: elapsed,
    );
  }

  /// The level reached by a new expense, if it moved the budget up a level;
  /// null if it stayed where it was. [spentNow] already includes
  /// [addedMinor].
  static BudgetLevel? crossed({
    required int spentNow,
    required int addedMinor,
    required int limit,
  }) {
    final before = levelOf(spentNow - addedMinor, limit);
    final after = levelOf(spentNow, limit);
    return after.index > before.index ? after : null;
  }
}
