import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/app_language.dart';
import '../../profile/domain/currency.dart';
import '../domain/goal.dart';
import '../domain/goal_rules.dart';

AppString metricLabel(GoalMetric m) => switch (m) {
  GoalMetric.saving => Strings.goalMetricSaving,
  GoalMetric.timeLogged => Strings.goalMetricTime,
  GoalMetric.sleep => Strings.goalMetricSleep,
  GoalMetric.exercise => Strings.goalMetricExercise,
};

AppString periodLabel(GoalPeriod p) => switch (p) {
  GoalPeriod.daily => Strings.goalPeriodDaily,
  GoalPeriod.weekly => Strings.goalPeriodWeekly,
  GoalPeriod.monthly => Strings.goalPeriodMonthly,
};

/// A number of the goal's own kind as words: money for saving, a length of
/// time for the rest.
String goalValue(Goal goal, int value, AppLanguage language) {
  if (goal.metric.isDuration) return DurationText.format(value, language);
  final currency =
      Currencies.byCode(goal.currencyCode ?? '') ?? Currencies.defaultCurrency;
  return NumberText.money(value, currency, language: language);
}

String goalsErrorMessage(GoalsError e) => switch (e) {
  GoalsError.targetTooLarge => Strings.goalErrTooLong.text,
  GoalsError.exists => Strings.goalErrExists.text,
  GoalsError.notFound => Strings.errSaveFailed.text,
  _ => Strings.goalErrTooLong.text,
};
