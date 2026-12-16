import '../../../shared/time/user_clock.dart';
import '../../ai/ask/domain/month_forecast.dart';

/// One bar of the forecast chart. [day] is what it is named after: a day of a
/// month before this one, or a day of this month.
class ForecastBar {
  const ForecastBar(this.day, this.amountMinor, {this.estimate = false});

  final CalendarDay day;
  final int amountMinor;

  /// Not spent yet: where the month may end.
  final bool estimate;
}

class ForecastBars {
  const ForecastBars(this.bars, {required this.byMonth});

  final List<ForecastBar> bars;

  /// True: a bar is a whole month. False: what had been spent in this month
  /// by a day of it, for someone with no earlier month to compare with.
  final bool byMonth;

  /// Earlier months shown at most.
  static const int months = 6;

  static ForecastBars of(
    List<Spend> expenses,
    CalendarDay today,
    MonthForecast forecast,
  ) {
    final estimate = ForecastBar(
      today,
      forecast.projectedMinor,
      estimate: true,
    );
    int index(CalendarDay d) => d.year * 12 + d.month - 1;
    final totals = <int, int>{};
    for (final e in expenses) {
      final i = index(e.day);
      if (i < index(today)) totals[i] = (totals[i] ?? 0) + e.amountMinor;
    }
    if (totals.isNotEmpty) {
      var first = totals.keys.reduce((a, b) => a < b ? a : b);
      if (first < index(today) - months) first = index(today) - months;
      final earlier = [
        for (var i = first; i < index(today); i++)
          ForecastBar(CalendarDay(i ~/ 12, i % 12 + 1, 1), totals[i] ?? 0),
      ];
      // Only months long ago would leave a row of empty bars.
      if (earlier.any((b) => b.amountMinor > 0)) {
        return ForecastBars([...earlier, estimate], byMonth: true);
      }
    }

    int upTo(int day) => expenses
        .where((e) => index(e.day) == index(today) && e.day.day <= day)
        .fold(0, (sum, e) => sum + e.amountMinor);
    return ForecastBars([
      for (final day in [for (var d = 7; d < today.day; d += 7) d, today.day])
        ForecastBar(CalendarDay(today.year, today.month, day), upTo(day)),
      estimate,
    ], byMonth: false);
  }
}
