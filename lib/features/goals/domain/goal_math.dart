import '../../finance/domain/transaction.dart';
import '../../health/domain/health_record.dart';
import '../../time/domain/time_entry.dart';

/// How far along a goal is.
class GoalStatus {
  const GoalStatus({required this.target, required this.done});

  final int target;

  /// What has been reached so far. May be below zero for saving (more spent
  /// than earned).
  final int done;

  /// Whole percent, rounded down (99.9% is 99); 0 when nothing is done or it
  /// is negative; above 100 when the goal is passed.
  int get percent => done <= 0 ? 0 : done * 100 ~/ target;

  /// How much of the bar to fill, never below empty or above full.
  double get fraction => done <= 0 ? 0 : (done / target).clamp(0.0, 1.0);

  bool get met => done >= target;

  /// What is still missing; zero once met.
  int get remaining => met ? 0 : target - done;
}

/// What the period has reached, worked out from the records. Whole numbers.
abstract class GoalMath {
  /// Income minus spending in [currencyCode].
  static int saved(Map<String, PeriodTotals> totals, String currencyCode) {
    final t = totals[currencyCode] ?? PeriodTotals.zero;
    return t.incomeMinor - t.expenseMinor;
  }

  /// Minutes logged, all of them or those of one category.
  static int minutesLogged(Iterable<TimeEntry> entries, {String? categoryId}) =>
      entries
          .where((e) => categoryId == null || e.categoryId == categoryId)
          .fold(0, (a, e) => a + e.minutes);

  /// Minutes asleep: every night that ended in the period.
  static int minutesSlept(Iterable<HealthRecord> records) =>
      records.whereType<SleepRecord>().fold(0, (a, r) => a + r.minutes);

  /// Minutes of exercise.
  static int minutesExercised(Iterable<HealthRecord> records) =>
      records.whereType<ExerciseRecord>().fold(0, (a, r) => a + r.minutes);
}
