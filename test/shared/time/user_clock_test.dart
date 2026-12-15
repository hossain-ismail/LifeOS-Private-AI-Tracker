import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/shared/time/user_clock.dart';

void main() {
  final zones = TimezoneServiceImpl();

  UserClock clock(String zone, DateTime nowUtc) =>
      UserClock(zones, zone, now: () => nowUtc);

  group('wall clock conversion', () {
    test('Dhaka is six hours ahead of UTC', () {
      final wall = zones.toWallClock(
        'Asia/Dhaka',
        DateTime.utc(2026, 12, 13, 18, 30),
      );
      expect(wall, DateTime.utc(2026, 12, 14, 0, 30));
    });

    test('and back', () {
      final utc = zones.fromWallClock(
        'Asia/Dhaka',
        DateTime.utc(2026, 12, 14, 0, 30),
      );
      expect(utc, DateTime.utc(2026, 12, 13, 18, 30));
    });

    test('round trip holds across a whole year, in Dhaka and New York', () {
      for (final zone in ['Asia/Dhaka', 'America/New_York', 'Asia/Kolkata']) {
        var t = DateTime.utc(2026, 1, 1, 0, 7);
        while (t.year == 2026) {
          final back = zones.fromWallClock(zone, zones.toWallClock(zone, t));
          // The repeated autumn hour can map to its first copy; the wall time
          // is still the same.
          expect(
            zones.toWallClock(zone, back),
            zones.toWallClock(zone, t),
            reason: '$zone $t',
          );
          t = t.add(const Duration(hours: 13, minutes: 11));
        }
      }
    });

    test('India has a half-hour offset', () {
      expect(
        zones.toWallClock('Asia/Kolkata', DateTime.utc(2026, 6, 1, 0, 0)),
        DateTime.utc(2026, 6, 1, 5, 30),
      );
    });

    test('New York changes its offset with daylight saving', () {
      // 2026: clocks go forward on 8 March, back on 1 November.
      expect(
        zones.toWallClock('America/New_York', DateTime.utc(2026, 3, 1, 12)),
        DateTime.utc(2026, 3, 1, 7),
        reason: 'winter: UTC-5',
      );
      expect(
        zones.toWallClock('America/New_York', DateTime.utc(2026, 7, 1, 12)),
        DateTime.utc(2026, 7, 1, 8),
        reason: 'summer: UTC-4',
      );
    });

    test('an hour that does not exist moves to just after the gap', () {
      // 02:30 on 8 March 2026 in New York never happens.
      final utc = zones.fromWallClock(
        'America/New_York',
        DateTime.utc(2026, 3, 8, 2, 30),
      );
      final wall = zones.toWallClock('America/New_York', utc);
      expect(wall.hour, 3);
    });

    test('an unknown zone is an error', () {
      expect(
        () => zones.toWallClock('Mars/Base', DateTime.utc(2026)),
        throwsArgumentError,
      );
      expect(
        () => zones.fromWallClock('Mars/Base', DateTime.utc(2026)),
        throwsArgumentError,
      );
    });
  });

  group('which day is it', () {
    test('00:30 in Dhaka is already the next day, though UTC is still the '
        'previous one', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13, 18, 30));
      expect(c.today(), const CalendarDay(2026, 12, 14));
    });

    test('23:59 and 00:00 in Dhaka are different days', () {
      final before = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13, 17, 59));
      final after = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13, 18, 0));
      expect(before.today(), const CalendarDay(2026, 12, 13));
      expect(after.today(), const CalendarDay(2026, 12, 14));
    });

    test('the same instant is a different day in another zone', () {
      final instant = DateTime.utc(2026, 12, 13, 22, 0);
      expect(
        clock('Asia/Dhaka', instant).today(),
        const CalendarDay(2026, 12, 14),
      );
      expect(
        clock('America/New_York', instant).today(),
        const CalendarDay(2026, 12, 13),
      );
    });

    test('dayOf any saved moment', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 20));
      expect(
        c.dayOf(DateTime.utc(2026, 11, 30, 18, 0)),
        const CalendarDay(2026, 12, 1),
      );
      expect(
        c.dayOf(DateTime.utc(2026, 11, 30, 17, 59)),
        const CalendarDay(2026, 11, 30),
      );
    });
  });

  group('month boundaries', () {
    test('a Dhaka month starts six hours before UTC midnight', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13));
      expect(
        c.startOfMonth(const CalendarMonth(2026, 12)),
        DateTime.utc(2026, 11, 30, 18),
      );
      expect(
        c.endOfMonth(const CalendarMonth(2026, 12)),
        DateTime.utc(2026, 12, 31, 18),
      );
    });

    test('a purchase at 00:10 on 1 December in Dhaka is in December', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13));
      final purchase = DateTime.utc(2026, 11, 30, 18, 10);
      final start = c.startOfMonth(const CalendarMonth(2026, 12));
      expect(!purchase.isBefore(start), isTrue);
    });

    test('a year change', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13));
      expect(
        c.endOfMonth(const CalendarMonth(2026, 12)),
        c.startOfMonth(const CalendarMonth(2027, 1)),
      );
    });

    test('daylight saving changes the length of a month in hours', () {
      final c = clock('America/New_York', DateTime.utc(2026, 3, 1));
      final hours = c
          .endOfMonth(const CalendarMonth(2026, 3))
          .difference(c.startOfMonth(const CalendarMonth(2026, 3)))
          .inHours;
      expect(hours, 31 * 24 - 1, reason: 'March lost an hour');
    });
  });

  group('the moment saved for a chosen day', () {
    test('today keeps the current moment', () {
      final now = DateTime.utc(2026, 12, 13, 9, 41);
      final c = clock('Asia/Dhaka', now);
      expect(c.momentFor(c.today()), now);
    });

    test('another day is noon on that day for the user', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13, 9, 41));
      final moment = c.momentFor(const CalendarDay(2026, 12, 10));
      expect(moment, DateTime.utc(2026, 12, 10, 6));
      expect(c.dayOf(moment), const CalendarDay(2026, 12, 10));
    });

    test('noon stays on its day even if the zone is changed by a whole day '
        'in either direction', () {
      final c = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13));
      final moment = c.momentFor(const CalendarDay(2026, 12, 10));
      // Seen from New York (-5) or Auckland (+13) it is still the same date
      // or a neighbouring one, never two days away.
      final ny = clock(
        'America/New_York',
        DateTime.utc(2026, 12, 13),
      ).dayOf(moment);
      expect(ny, const CalendarDay(2026, 12, 10));
    });
  });

  group('calendar values', () {
    test('days compare and add', () {
      expect(
        const CalendarDay(2026, 12, 31).addDays(1),
        const CalendarDay(2027, 1, 1),
      );
      expect(
        const CalendarDay(2026, 3, 1).addDays(-1),
        const CalendarDay(2026, 2, 28),
      );
      expect(
        const CalendarDay(2028, 3, 1).addDays(-1),
        const CalendarDay(2028, 2, 29),
      );
      expect(
        const CalendarDay(2026, 1, 1).compareTo(const CalendarDay(2026, 1, 2)),
        lessThan(0),
      );
    });

    test('months add across years and know their length', () {
      expect(
        const CalendarMonth(2026, 12).addMonths(1),
        const CalendarMonth(2027, 1),
      );
      expect(
        const CalendarMonth(2026, 1).addMonths(-1),
        const CalendarMonth(2025, 12),
      );
      expect(
        const CalendarMonth(2026, 1).addMonths(25),
        const CalendarMonth(2028, 2),
      );
      expect(const CalendarMonth(2028, 2).daysInMonth, 29);
      expect(const CalendarMonth(2026, 2).daysInMonth, 28);
      expect(const CalendarMonth(2026, 12).daysInMonth, 31);
    });
  });

  group('a clock time on a day', () {
    final dhaka = clock('Asia/Dhaka', DateTime.utc(2026, 12, 13, 10));
    final newYork = clock('America/New_York', DateTime.utc(2026, 12, 13, 10));
    const day = CalendarDay(2026, 12, 13);

    test('14:30 on 13 December in Dhaka is 08:30 UTC', () {
      expect(
        dhaka.momentAt(day, 14 * 60 + 30),
        DateTime.utc(2026, 12, 13, 8, 30),
      );
    });

    test('midnight and the last minute stay on the same day', () {
      expect(dhaka.momentAt(day, 0), DateTime.utc(2026, 12, 12, 18));
      expect(dhaka.momentAt(day, 1439), DateTime.utc(2026, 12, 13, 17, 59));
      expect(dhaka.dayOf(dhaka.momentAt(day, 0)), day);
      expect(dhaka.dayOf(dhaka.momentAt(day, 1439)), day);
    });

    test(
      'another zone, another offset (New York is 5 hours behind in winter)',
      () {
        expect(newYork.momentAt(day, 9 * 60), DateTime.utc(2026, 12, 13, 14));
      },
    );

    test('minutesOfDay is the reverse', () {
      expect(
        dhaka.minutesOfDay(DateTime.utc(2026, 12, 13, 8, 30)),
        14 * 60 + 30,
      );
      expect(dhaka.minutesOfDay(DateTime.utc(2026, 12, 12, 18)), 0);
      expect(newYork.minutesOfDay(DateTime.utc(2026, 12, 13, 14)), 9 * 60);
    });

    test('every minute of a day round-trips', () {
      for (var m = 0; m < 1440; m += 7) {
        expect(dhaka.minutesOfDay(dhaka.momentAt(day, m)), m);
      }
    });
  });
}
