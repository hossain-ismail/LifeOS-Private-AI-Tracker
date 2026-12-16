import '../../../../shared/time/user_clock.dart';

/// A period a question can name. The model or the rules only pick one of
/// these names; Dart works out the real dates.
enum AskPeriodKind {
  today,
  yesterday,
  lastNight,
  thisWeek,
  lastWeek,
  last7Days,
  last30Days,
  thisMonth,
  lastMonth,
  thisYear,
  lastYear,
  allTime,

  /// The last [AskPeriod.n] days, today included.
  lastNDays,

  /// The nearest past [AskPeriod.weekday] (1 = Monday ... 7 = Sunday).
  weekday,
}

class AskPeriod {
  const AskPeriod(this.kind, {this.n, this.weekday});

  static const today = AskPeriod(AskPeriodKind.today);
  static const yesterday = AskPeriod(AskPeriodKind.yesterday);
  static const lastNight = AskPeriod(AskPeriodKind.lastNight);
  static const thisWeek = AskPeriod(AskPeriodKind.thisWeek);
  static const lastWeek = AskPeriod(AskPeriodKind.lastWeek);
  static const last7Days = AskPeriod(AskPeriodKind.last7Days);
  static const last30Days = AskPeriod(AskPeriodKind.last30Days);
  static const thisMonth = AskPeriod(AskPeriodKind.thisMonth);
  static const lastMonth = AskPeriod(AskPeriodKind.lastMonth);
  static const thisYear = AskPeriod(AskPeriodKind.thisYear);
  static const lastYear = AskPeriod(AskPeriodKind.lastYear);
  static const allTime = AskPeriod(AskPeriodKind.allTime);

  factory AskPeriod.lastDays(int n) => AskPeriod(AskPeriodKind.lastNDays, n: n);
  factory AskPeriod.onWeekday(int weekday) =>
      AskPeriod(AskPeriodKind.weekday, weekday: weekday);

  final AskPeriodKind kind;
  final int? n;
  final int? weekday;

  @override
  bool operator ==(Object other) =>
      other is AskPeriod &&
      other.kind == kind &&
      other.n == n &&
      other.weekday == weekday;

  @override
  int get hashCode => Object.hash(kind, n, weekday);

  @override
  String toString() =>
      'AskPeriod($kind${n == null ? '' : ', n: $n'}'
      '${weekday == null ? '' : ', weekday: $weekday'})';
}

/// First and last day of a period, both included, in the user's own days.
class DayRange {
  const DayRange(this.first, this.last);

  final CalendarDay first;
  final CalendarDay last;

  int get days => last.wallStart.difference(first.wallStart).inDays + 1;

  bool contains(CalendarDay d) =>
      d.compareTo(first) >= 0 && d.compareTo(last) <= 0;

  @override
  bool operator ==(Object other) =>
      other is DayRange && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => '$first..$last';
}

/// Turns a period name into real days for this user.
class PeriodResolver {
  const PeriodResolver({required this.clock, required this.weekStart});

  final UserClock clock;

  /// The first day of the week the user chose (`DateTime.weekday`).
  final int weekStart;

  /// "Everything" starts here.
  static const CalendarDay beginning = CalendarDay(2000, 1, 1);

  static const int maxDays = 3660;

  DayRange resolve(AskPeriod p) {
    final today = clock.today();
    switch (p.kind) {
      case AskPeriodKind.today:
      case AskPeriodKind.lastNight:
        return DayRange(today, today);
      case AskPeriodKind.yesterday:
        final y = today.addDays(-1);
        return DayRange(y, y);
      case AskPeriodKind.thisWeek:
        return DayRange(today.startOfWeek(weekStart), today);
      case AskPeriodKind.lastWeek:
        final start = today.startOfWeek(weekStart).addDays(-7);
        return DayRange(start, start.addDays(6));
      case AskPeriodKind.last7Days:
        return DayRange(today.addDays(-6), today);
      case AskPeriodKind.last30Days:
        return DayRange(today.addDays(-29), today);
      case AskPeriodKind.thisMonth:
        return DayRange(CalendarDay(today.year, today.month, 1), today);
      case AskPeriodKind.lastMonth:
        final m = CalendarMonth.fromDay(today).addMonths(-1);
        return DayRange(
          CalendarDay(m.year, m.month, 1),
          CalendarDay(m.year, m.month, m.daysInMonth),
        );
      case AskPeriodKind.thisYear:
        return DayRange(CalendarDay(today.year, 1, 1), today);
      case AskPeriodKind.lastYear:
        return DayRange(
          CalendarDay(today.year - 1, 1, 1),
          CalendarDay(today.year - 1, 12, 31),
        );
      case AskPeriodKind.allTime:
        return DayRange(beginning, today);
      case AskPeriodKind.lastNDays:
        final n = (p.n ?? 1).clamp(1, maxDays);
        return DayRange(today.addDays(-(n - 1)), today);
      case AskPeriodKind.weekday:
        final w = p.weekday ?? today.weekday;
        // The nearest day before today with that weekday, never today.
        var back = (today.weekday - w) % 7;
        if (back == 0) back = 7;
        final d = today.addDays(-back);
        return DayRange(d, d);
    }
  }

  /// The period to compare with ("than last month?"): the one right before.
  DayRange previous(AskPeriod p) {
    final r = resolve(p);
    switch (p.kind) {
      case AskPeriodKind.thisWeek:
      case AskPeriodKind.lastWeek:
        final start = r.first.addDays(-7);
        return DayRange(start, start.addDays(r.days - 1));
      case AskPeriodKind.lastMonth:
        // A complete month is compared with the whole month before it.
        final m = CalendarMonth.fromDay(r.first).addMonths(-1);
        return DayRange(
          CalendarDay(m.year, m.month, 1),
          CalendarDay(m.year, m.month, m.daysInMonth),
        );
      case AskPeriodKind.thisMonth:
        final m = CalendarMonth.fromDay(r.first).addMonths(-1);
        final firstDay = CalendarDay(m.year, m.month, 1);
        // The same number of days as this month so far, never past the end.
        final length = r.days.clamp(1, m.daysInMonth);
        return DayRange(firstDay, firstDay.addDays(length - 1));
      case AskPeriodKind.thisYear:
      case AskPeriodKind.lastYear:
        final y = r.first.year - 1;
        return DayRange(
          CalendarDay(y, 1, 1),
          CalendarDay(
                    y,
                    12,
                    31,
                  ).compareTo(CalendarDay(y, r.last.month, r.last.day)) <
                  0
              ? CalendarDay(y, 12, 31)
              : CalendarDay(y, r.last.month, r.last.day),
        );
      default:
        final start = r.first.addDays(-r.days);
        return DayRange(start, start.addDays(r.days - 1));
    }
  }

  /// UTC moments for a database query: the start of the first day, and the
  /// start of the day after the last (exclusive).
  ({DateTime from, DateTime to}) utc(DayRange r) => (
    from: clock.startOfDay(r.first),
    to: clock.startOfDay(r.last.addDays(1)),
  );
}
