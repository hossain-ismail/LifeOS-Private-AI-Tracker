import '../../../shared/time/user_clock.dart';

/// What a goal measures. Every goal is "at least this much".
enum GoalMetric {
  /// Money kept: income minus spending in the period, in the user's currency.
  saving,

  /// Time logged in the Time tab, in all categories or one.
  timeLogged,

  /// Time asleep.
  sleep,

  /// Time spent exercising.
  exercise,
}

/// Which part of the app a metric comes from.
enum GoalModule { money, time, health }

extension GoalMetricInfo on GoalMetric {
  GoalModule get module => switch (this) {
    GoalMetric.saving => GoalModule.money,
    GoalMetric.timeLogged => GoalModule.time,
    GoalMetric.sleep || GoalMetric.exercise => GoalModule.health,
  };

  /// True when the target is a length of time (minutes); false for money.
  bool get isDuration => this != GoalMetric.saving;
}

enum GoalPeriod { daily, weekly, monthly }

/// A goal: reach [target] in each [period].
///
/// [target] is in the smallest money unit for [GoalMetric.saving] and in
/// minutes for everything else.
class Goal {
  const Goal({
    required this.id,
    required this.metric,
    required this.period,
    required this.target,
    required this.categoryId,
    required this.currencyCode,
    required this.startDay,
  });

  final String id;
  final GoalMetric metric;
  final GoalPeriod period;
  final int target;

  /// Only for [GoalMetric.timeLogged]: count one category. Null counts all.
  final String? categoryId;

  /// Only for [GoalMetric.saving]: the currency it is counted in.
  final String? currencyCode;

  /// The day it was set.
  final CalendarDay startDay;
}

class GoalDraft {
  const GoalDraft({
    required this.metric,
    required this.period,
    required this.target,
    required this.startDay,
    this.categoryId,
    this.currencyCode,
  });

  final GoalMetric metric;
  final GoalPeriod period;
  final int target;
  final CalendarDay startDay;
  final String? categoryId;
  final String? currencyCode;
}
