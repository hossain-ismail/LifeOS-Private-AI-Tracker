import '../../features/profile/domain/timezone_service.dart';

/// A calendar day with no time, no zone: 13 December 2026.
class CalendarDay implements Comparable<CalendarDay> {
  const CalendarDay(this.year, this.month, this.day);

  factory CalendarDay.fromWall(DateTime wall) =>
      CalendarDay(wall.year, wall.month, wall.day);

  final int year;
  final int month;
  final int day;

  /// 1 for Monday to 7 for Sunday (as `DateTime.weekday`).
  int get weekday => wallStart.weekday;

  /// The first day of the week this day is in, for a week that begins on
  /// [weekStart] (`DateTime.monday` to `DateTime.sunday`).
  CalendarDay startOfWeek(int weekStart) =>
      addDays(-((weekday - weekStart + 7) % 7));

  /// Midnight of this day as the zone's wall fields (flagged UTC).
  DateTime get wallStart => DateTime.utc(year, month, day);

  CalendarDay addDays(int days) =>
      CalendarDay.fromWall(wallStart.add(Duration(days: days)));

  @override
  int compareTo(CalendarDay other) => wallStart.compareTo(other.wallStart);

  @override
  bool operator ==(Object other) =>
      other is CalendarDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// A month, as year and month number (1 to 12).
class CalendarMonth implements Comparable<CalendarMonth> {
  const CalendarMonth(this.year, this.month);

  factory CalendarMonth.fromDay(CalendarDay day) =>
      CalendarMonth(day.year, day.month);

  final int year;
  final int month;

  CalendarMonth addMonths(int n) {
    final index = year * 12 + (month - 1) + n;
    return CalendarMonth(index ~/ 12, index % 12 + 1);
  }

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  @override
  int compareTo(CalendarMonth other) =>
      (year * 12 + month).compareTo(other.year * 12 + other.month);

  @override
  bool operator ==(Object other) =>
      other is CalendarMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}

/// What "today", "this month" and "which day was this" mean for the user:
/// always in the user's own time zone, never the phone's and never UTC.
/// Times saved in the database are UTC moments; this turns them into days.
class UserClock {
  UserClock(this._zones, this.timezoneId, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final TimezoneService _zones;
  final String timezoneId;
  final DateTime Function() _now;

  /// The current moment, UTC.
  DateTime now() => _now().toUtc();

  /// The wall clock fields of [utc] in the user's zone.
  DateTime wall(DateTime utc) => _zones.toWallClock(timezoneId, utc);

  /// The user's today.
  CalendarDay today() => dayOf(now());

  /// The calendar day [utc] falls on for the user.
  CalendarDay dayOf(DateTime utc) => CalendarDay.fromWall(wall(utc));

  /// The moment the user's [day] begins (00:00 on their wall), UTC.
  DateTime startOfDay(CalendarDay day) =>
      _zones.fromWallClock(timezoneId, day.wallStart);

  /// The moment [month] begins for the user, UTC (inclusive).
  DateTime startOfMonth(CalendarMonth month) =>
      startOfDay(CalendarDay(month.year, month.month, 1));

  /// The moment the next month begins, UTC (exclusive end of [month]).
  DateTime endOfMonth(CalendarMonth month) => startOfMonth(month.addMonths(1));

  /// The UTC moment of [minutesOfDay] (0 to 1439, e.g. 14:30 is 870) on the
  /// user's [day]. For a time the user picked on a clock.
  DateTime momentAt(CalendarDay day, int minutesOfDay) => _zones.fromWallClock(
    timezoneId,
    DateTime.utc(
      day.year,
      day.month,
      day.day,
      minutesOfDay ~/ 60,
      minutesOfDay % 60,
    ),
  );

  /// Minutes since midnight (0 to 1439) of [utc] on the user's clock.
  int minutesOfDay(DateTime utc) {
    final w = wall(utc);
    return w.hour * 60 + w.minute;
  }

  /// The moment to record for a transaction on [day]: if [day] is today, the
  /// current moment; any other day, 12:00 on that day, so a later change of
  /// time zone cannot move it to a neighbouring day.
  DateTime momentFor(CalendarDay day) {
    if (day == today()) return now();
    return _zones.fromWallClock(
      timezoneId,
      DateTime.utc(day.year, day.month, day.day, 12),
    );
  }
}
