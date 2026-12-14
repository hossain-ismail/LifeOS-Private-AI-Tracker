import '../../../shared/time/user_clock.dart';

/// How often a budget starts again. Saved by name.
enum BudgetPeriod { monthly, weekly }

/// A spending limit: for everything (no category) or for one category, for
/// each month or each week.
class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.amountMinor,
    required this.period,
    required this.currencyCode,
    required this.startDay,
  });

  final String id;

  /// The category it limits, or null for a budget on all spending.
  final String? categoryId;

  /// The limit, in the smallest unit of [currencyCode].
  final int amountMinor;
  final BudgetPeriod period;
  final String currencyCode;

  /// The day the budget was set. It does not apply to periods that ended
  /// before this day.
  final CalendarDay startDay;

  bool get isTotal => categoryId == null;

  Budget copyWith({int? amountMinor}) => Budget(
    id: id,
    categoryId: categoryId,
    amountMinor: amountMinor ?? this.amountMinor,
    period: period,
    currencyCode: currencyCode,
    startDay: startDay,
  );
}

/// What the user enters for a new budget.
class BudgetDraft {
  const BudgetDraft({
    required this.categoryId,
    required this.amountMinor,
    required this.period,
    required this.currencyCode,
    required this.startDay,
  });

  final String? categoryId;
  final int amountMinor;
  final BudgetPeriod period;
  final String currencyCode;
  final CalendarDay startDay;
}

/// One month or one week, in the user's days.
class PeriodRange {
  const PeriodRange({
    required this.start,
    required this.endExclusive,
    required this.startUtc,
    required this.endUtc,
  });

  /// First day, and the day after the last.
  final CalendarDay start;
  final CalendarDay endExclusive;

  /// The same limits as moments, for asking the database.
  final DateTime startUtc;
  final DateTime endUtc;

  int get totalDays =>
      endExclusive.wallStart.difference(start.wallStart).inDays;

  /// Days from the start up to and including [today], at most [totalDays].
  int daysElapsed(CalendarDay today) {
    final days = today.wallStart.difference(start.wallStart).inDays + 1;
    return days.clamp(0, totalDays);
  }

  bool contains(CalendarDay day) =>
      day.compareTo(start) >= 0 && day.compareTo(endExclusive) < 0;
}

/// Works out the month or week that holds a day.
abstract class BudgetPeriods {
  /// The week starts on Saturday where the profile currency is the taka,
  /// otherwise on Monday.
  static int weekStartFor(String currencyCode) =>
      currencyCode == 'BDT' ? DateTime.saturday : DateTime.monday;

  static PeriodRange containing(
    BudgetPeriod period,
    CalendarDay day,
    UserClock clock, {
    required int weekStart,
  }) {
    final CalendarDay start;
    final CalendarDay end;
    switch (period) {
      case BudgetPeriod.monthly:
        start = CalendarDay(day.year, day.month, 1);
        final next = CalendarMonth.fromDay(day).addMonths(1);
        end = CalendarDay(next.year, next.month, 1);
      case BudgetPeriod.weekly:
        start = day.startOfWeek(weekStart);
        end = start.addDays(7);
    }
    return PeriodRange(
      start: start,
      endExclusive: end,
      startUtc: clock.startOfDay(start),
      endUtc: clock.startOfDay(end),
    );
  }
}
