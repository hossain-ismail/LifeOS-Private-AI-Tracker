import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/domain/budget.dart';
import 'goal.dart';

enum GoalsError {
  targetNotPositive,
  targetTooLarge,
  categoryNotAllowed,
  currencyMissing,
  exists,
  notFound,
}

class GoalsException implements Exception {
  const GoalsException(this.error);
  final GoalsError error;

  @override
  String toString() => 'GoalsException($error)';
}

abstract class GoalRules {
  /// The longest a duration goal can be: all the minutes of the period.
  static int maxMinutes(GoalPeriod p) => switch (p) {
    GoalPeriod.daily => 24 * 60,
    GoalPeriod.weekly => 7 * 24 * 60,
    GoalPeriod.monthly => 31 * 24 * 60,
  };

  static GoalsError? problem(GoalDraft d) {
    if (d.target <= 0) return GoalsError.targetNotPositive;
    final max = d.metric.isDuration
        ? maxMinutes(d.period)
        : AmountParser.maxMinor;
    if (d.target > max) return GoalsError.targetTooLarge;
    if (d.categoryId != null && d.metric != GoalMetric.timeLogged) {
      return GoalsError.categoryNotAllowed;
    }
    if (d.metric == GoalMetric.saving && d.currencyCode == null) {
      return GoalsError.currencyMissing;
    }
    return null;
  }

  /// True when [a] and [b] measure the same thing in the same period (only
  /// one goal for each).
  static bool sameTarget(Goal a, GoalDraft b) =>
      a.metric == b.metric &&
      a.period == b.period &&
      a.categoryId == b.categoryId &&
      a.currencyCode == b.currencyCode;

  /// The day range of the period that holds [day], on the user's calendar.
  static PeriodRange rangeOf(
    GoalPeriod period,
    CalendarDay day,
    UserClock clock, {
    required int weekStart,
  }) => switch (period) {
    GoalPeriod.daily => PeriodRange(
      start: day,
      endExclusive: day.addDays(1),
      startUtc: clock.startOfDay(day),
      endUtc: clock.startOfDay(day.addDays(1)),
    ),
    GoalPeriod.weekly => BudgetPeriods.containing(
      BudgetPeriod.weekly,
      day,
      clock,
      weekStart: weekStart,
    ),
    GoalPeriod.monthly => BudgetPeriods.containing(
      BudgetPeriod.monthly,
      day,
      clock,
      weekStart: weekStart,
    ),
  };
}
