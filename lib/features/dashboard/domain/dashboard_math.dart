import '../../finance/domain/transaction.dart';
import '../../health/domain/health_record.dart';

enum Greeting { morning, afternoon, evening, night }

/// Small decisions the Home screen makes. Pure: no screen, no database.
abstract class DashboardMath {
  /// Which greeting fits an hour of the user's day (0 to 23).
  static Greeting greetingFor(int hour) {
    if (hour >= 5 && hour < 12) return Greeting.morning;
    if (hour >= 12 && hour < 17) return Greeting.afternoon;
    if (hour >= 17 && hour < 21) return Greeting.evening;
    return Greeting.night;
  }

  /// How long ago a night's sleep may have ended and still be "last night".
  static const Duration sleepFreshness = Duration(hours: 36);

  /// [sleep] if it ended within [sleepFreshness] of [nowUtc] (and not in the
  /// future), else null: an old record would be a misleading "last night".
  static SleepRecord? lastNight(SleepRecord? sleep, DateTime nowUtc) {
    if (sleep == null) return null;
    final age = nowUtc.difference(sleep.endAt);
    if (age.isNegative) {
      // A few minutes of clock slack; anything further ahead is not trusted.
      return age > const Duration(minutes: -5) ? sleep : null;
    }
    return age <= sleepFreshness ? sleep : null;
  }

  /// What was spent in [currencyCode], from per-currency totals.
  static int spentIn(Map<String, PeriodTotals> totals, String currencyCode) =>
      (totals[currencyCode] ?? PeriodTotals.zero).expenseMinor;
}
