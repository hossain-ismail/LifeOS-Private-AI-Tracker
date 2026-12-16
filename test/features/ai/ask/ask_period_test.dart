import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

void main() {
  // Sunday 13 December 2026, 21:00 in Dhaka (15:00 UTC).
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 13, 15),
  );
  PeriodResolver at({int weekStart = DateTime.saturday, UserClock? c}) =>
      PeriodResolver(clock: c ?? clock, weekStart: weekStart);
  DayRange r(AskPeriod p, {int weekStart = DateTime.saturday}) =>
      at(weekStart: weekStart).resolve(p);
  const d = CalendarDay.new;

  test('today, yesterday and last night', () {
    expect(r(AskPeriod.today), DayRange(d(2026, 12, 13), d(2026, 12, 13)));
    expect(r(AskPeriod.yesterday), DayRange(d(2026, 12, 12), d(2026, 12, 12)));
    expect(r(AskPeriod.lastNight), DayRange(d(2026, 12, 13), d(2026, 12, 13)));
  });

  test('weeks follow the first day the user chose (Saturday)', () {
    expect(r(AskPeriod.thisWeek), DayRange(d(2026, 12, 12), d(2026, 12, 13)));
    expect(r(AskPeriod.lastWeek), DayRange(d(2026, 12, 5), d(2026, 12, 11)));
  });

  test('weeks starting on Monday or Sunday', () {
    expect(
      r(AskPeriod.thisWeek, weekStart: DateTime.monday),
      DayRange(d(2026, 12, 7), d(2026, 12, 13)),
    );
    expect(
      r(AskPeriod.lastWeek, weekStart: DateTime.monday),
      DayRange(d(2026, 11, 30), d(2026, 12, 6)),
    );
    expect(
      r(AskPeriod.thisWeek, weekStart: DateTime.sunday),
      DayRange(d(2026, 12, 13), d(2026, 12, 13)),
    );
    expect(
      r(AskPeriod.lastWeek, weekStart: DateTime.sunday),
      DayRange(d(2026, 12, 6), d(2026, 12, 12)),
    );
  });

  test('rolling windows include today', () {
    expect(r(AskPeriod.last7Days), DayRange(d(2026, 12, 7), d(2026, 12, 13)));
    expect(r(AskPeriod.last30Days), DayRange(d(2026, 11, 14), d(2026, 12, 13)));
    expect(
      r(AskPeriod.lastDays(10)),
      DayRange(d(2026, 12, 4), d(2026, 12, 13)),
    );
    expect(
      r(AskPeriod.lastDays(1)),
      DayRange(d(2026, 12, 13), d(2026, 12, 13)),
    );
    expect(r(AskPeriod.lastDays(40)).days, 40);
  });

  test('a silly number of days is kept in range', () {
    expect(r(AskPeriod.lastDays(0)).days, 1);
    expect(r(AskPeriod.lastDays(-5)).days, 1);
    expect(r(AskPeriod.lastDays(999999)).days, PeriodResolver.maxDays);
  });

  test('months and years', () {
    expect(r(AskPeriod.thisMonth), DayRange(d(2026, 12, 1), d(2026, 12, 13)));
    expect(r(AskPeriod.lastMonth), DayRange(d(2026, 11, 1), d(2026, 11, 30)));
    expect(r(AskPeriod.thisYear), DayRange(d(2026, 1, 1), d(2026, 12, 13)));
    expect(r(AskPeriod.lastYear), DayRange(d(2025, 1, 1), d(2025, 12, 31)));
  });

  test('last month across a year end and in February', () {
    final jan = UserClock(
      FakeTimezones(),
      'Asia/Dhaka',
      now: () => DateTime.utc(2027, 1, 15, 6),
    );
    expect(
      at(c: jan).resolve(AskPeriod.lastMonth),
      DayRange(d(2026, 12, 1), d(2026, 12, 31)),
    );
    final mar = UserClock(
      FakeTimezones(),
      'Asia/Dhaka',
      now: () => DateTime.utc(2028, 3, 10, 6),
    );
    expect(
      at(c: mar).resolve(AskPeriod.lastMonth),
      DayRange(d(2028, 2, 1), d(2028, 2, 29)),
    );
  });

  test('all time starts long ago and ends today', () {
    expect(
      r(AskPeriod.allTime),
      DayRange(PeriodResolver.beginning, d(2026, 12, 13)),
    );
  });

  test('a weekday name is the nearest past one, never today', () {
    // Today is Sunday.
    expect(r(AskPeriod.onWeekday(DateTime.friday)).first, d(2026, 12, 11));
    expect(r(AskPeriod.onWeekday(DateTime.monday)).first, d(2026, 12, 7));
    expect(r(AskPeriod.onWeekday(DateTime.saturday)).first, d(2026, 12, 12));
    expect(r(AskPeriod.onWeekday(DateTime.sunday)).first, d(2026, 12, 6));
    expect(r(AskPeriod.onWeekday(DateTime.friday)).days, 1);
  });

  test('"today" follows the user\'s clock, not UTC', () {
    // 20:00 UTC on the 13th is already the 14th in Dhaka.
    final late = UserClock(
      FakeTimezones(),
      'Asia/Dhaka',
      now: () => DateTime.utc(2026, 12, 13, 20),
    );
    expect(at(c: late).resolve(AskPeriod.today).first, d(2026, 12, 14));
  });

  group('previous period', () {
    DayRange prev(AskPeriod p, {int weekStart = DateTime.saturday}) =>
        at(weekStart: weekStart).previous(p);

    test('this month is compared with the same stretch of last month', () {
      expect(
        prev(AskPeriod.thisMonth),
        DayRange(d(2026, 11, 1), d(2026, 11, 13)),
      );
    });
    test('this month in a short previous month is cut at its end', () {
      final mar = UserClock(
        FakeTimezones(),
        'Asia/Dhaka',
        now: () => DateTime.utc(2027, 3, 31, 6),
      );
      expect(
        at(c: mar).previous(AskPeriod.thisMonth),
        DayRange(d(2027, 2, 1), d(2027, 2, 28)),
      );
    });
    test('last month is compared with the month before it', () {
      expect(
        prev(AskPeriod.lastMonth),
        DayRange(d(2026, 10, 1), d(2026, 10, 31)),
      );
    });
    test('weeks', () {
      expect(
        prev(AskPeriod.thisWeek),
        DayRange(d(2026, 12, 5), d(2026, 12, 6)),
      );
      expect(
        prev(AskPeriod.lastWeek),
        DayRange(d(2026, 11, 28), d(2026, 12, 4)),
      );
    });
    test('rolling windows and single days shift back by their length', () {
      expect(
        prev(AskPeriod.last7Days),
        DayRange(d(2026, 11, 30), d(2026, 12, 6)),
      );
      expect(
        prev(AskPeriod.last30Days),
        DayRange(d(2026, 10, 15), d(2026, 11, 13)),
      );
      expect(prev(AskPeriod.today), DayRange(d(2026, 12, 12), d(2026, 12, 12)));
      expect(
        prev(AskPeriod.yesterday),
        DayRange(d(2026, 12, 11), d(2026, 12, 11)),
      );
    });
    test('years', () {
      expect(
        prev(AskPeriod.thisYear),
        DayRange(d(2025, 1, 1), d(2025, 12, 13)),
      );
      expect(
        prev(AskPeriod.lastYear),
        DayRange(d(2024, 1, 1), d(2024, 12, 31)),
      );
    });
  });

  test('UTC bounds for a database query: start of the first day to the start after the last', () {
    final range = at().utc(DayRange(d(2026, 12, 12), d(2026, 12, 13)));
    // 00:00 in Dhaka is 18:00 UTC the day before.
    expect(range.from, DateTime.utc(2026, 12, 11, 18));
    expect(range.to, DateTime.utc(2026, 12, 13, 18));
  });

  test('DayRange basics and AskPeriod equality', () {
    final x = DayRange(d(2026, 12, 1), d(2026, 12, 10));
    expect(x.days, 10);
    expect(x.contains(d(2026, 12, 1)), isTrue);
    expect(x.contains(d(2026, 12, 10)), isTrue);
    expect(x.contains(d(2026, 12, 11)), isFalse);
    expect(x.contains(d(2026, 11, 30)), isFalse);
    expect(AskPeriod.lastDays(5), AskPeriod.lastDays(5));
    expect(AskPeriod.lastDays(5), isNot(AskPeriod.lastDays(6)));
    expect(AskPeriod.onWeekday(5), isNot(AskPeriod.onWeekday(6)));
    expect(AskPeriod.today.hashCode, AskPeriod.today.hashCode);
    expect(AskPeriod.lastDays(3).toString(), contains('n: 3'));
  });
}
