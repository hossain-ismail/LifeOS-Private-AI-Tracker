import '../../../../shared/time/user_clock.dart';

/// One expense, reduced to what a forecast needs.
typedef Spend = ({CalendarDay day, int amountMinor});

/// Where the month is heading if the user keeps spending as they have.
class MonthForecast {
  const MonthForecast({
    required this.spentMinor,
    required this.perDayMinor,
    required this.projectedMinor,
    required this.daysLeft,
    required this.paceDays,
    required this.oneOffs,
  });

  /// Spent this month, today included.
  final int spentMinor;

  /// The usual spending of one day.
  final int perDayMinor;

  /// Spent by the end of the month: what is spent plus the pace for the days
  /// still to come.
  final int projectedMinor;

  /// Days after today until the month ends.
  final int daysLeft;

  /// How many days of records the pace comes from.
  final int paceDays;

  /// Big payments left out of the pace (they are still counted as spent).
  final int oneOffs;

  int get stillToSpendMinor => projectedMinor - spentMinor;

  /// The pace looks at this many days at most.
  static const int window = 30;

  /// Fewer days of records than this is not enough to say anything.
  static const int minimumDays = 3;

  /// A payment this many times the usual one is not part of the daily pace.
  static const int oneOffTimes = 5;

  /// With fewer payments than this, none is called unusual.
  static const int oneOffNeeds = 5;

  /// Null when there are not enough records yet.
  static MonthForecast? of(List<Spend> expenses, CalendarDay today) {
    final past = [
      for (final e in expenses)
        if (e.day.compareTo(today) <= 0) e,
    ];
    if (past.isEmpty) return null;

    var first = past.first.day;
    for (final e in past) {
      if (e.day.compareTo(first) < 0) first = e.day;
    }
    var from = today.addDays(-(window - 1));
    if (first.compareTo(from) > 0) from = first;
    final days = today.wallStart.difference(from.wallStart).inDays + 1;
    if (days < minimumDays) return null;

    final recent = [
      for (final e in past)
        if (e.day.compareTo(from) >= 0) e.amountMinor,
    ];
    final usual = _median(recent);
    bool isOneOff(int amount) =>
        recent.length >= oneOffNeeds && amount > oneOffTimes * usual;
    var paced = 0;
    var oneOffs = 0;
    for (final amount in recent) {
      if (isOneOff(amount)) {
        oneOffs++;
      } else {
        paced += amount;
      }
    }

    var spent = 0;
    for (final e in past) {
      if (e.day.year == today.year && e.day.month == today.month) {
        spent += e.amountMinor;
      }
    }
    final lastDay = DateTime.utc(today.year, today.month + 1, 0).day;
    final left = lastDay - today.day;
    // Rounded once, at the end, so the days do not add up rounding errors.
    final toCome = (paced * left / days).round();
    return MonthForecast(
      spentMinor: spent,
      perDayMinor: (paced / days).round(),
      projectedMinor: spent + toCome,
      daysLeft: left,
      paceDays: days,
      oneOffs: oneOffs,
    );
  }

  static int _median(List<int> values) {
    if (values.isEmpty) return 0;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) ~/ 2;
  }
}
