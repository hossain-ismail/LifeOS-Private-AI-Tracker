import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/dashboard/domain/dashboard_math.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/health/domain/health_record.dart';

final now = DateTime.utc(2026, 12, 13, 10);

SleepRecord sleep(DateTime end) => SleepRecord(
  id: 's',
  note: null,
  startAt: end.subtract(const Duration(hours: 8)),
  endAt: end,
);

void main() {
  group('greeting', () {
    test('by the hour', () {
      expect(DashboardMath.greetingFor(5), Greeting.morning);
      expect(DashboardMath.greetingFor(11), Greeting.morning);
      expect(DashboardMath.greetingFor(12), Greeting.afternoon);
      expect(DashboardMath.greetingFor(16), Greeting.afternoon);
      expect(DashboardMath.greetingFor(17), Greeting.evening);
      expect(DashboardMath.greetingFor(20), Greeting.evening);
      expect(DashboardMath.greetingFor(21), Greeting.night);
      expect(DashboardMath.greetingFor(23), Greeting.night);
      expect(DashboardMath.greetingFor(0), Greeting.night);
      expect(DashboardMath.greetingFor(4), Greeting.night);
    });

    test('every hour has one', () {
      for (var h = 0; h < 24; h++) {
        expect(Greeting.values, contains(DashboardMath.greetingFor(h)));
      }
    });
  });

  group('last night', () {
    test('this morning is last night', () {
      final s = sleep(now.subtract(const Duration(hours: 3)));
      expect(DashboardMath.lastNight(s, now), same(s));
    });

    test('up to 36 hours, not a minute more', () {
      final edge = sleep(now.subtract(const Duration(hours: 36)));
      final over = sleep(now.subtract(const Duration(hours: 36, minutes: 1)));
      expect(DashboardMath.lastNight(edge, now), same(edge));
      expect(DashboardMath.lastNight(over, now), isNull);
    });

    test('nothing recorded is nothing', () {
      expect(DashboardMath.lastNight(null, now), isNull);
    });

    test(
      'waking a few minutes ahead of the clock is fine; far ahead is not',
      () {
        final slack = sleep(now.add(const Duration(minutes: 4)));
        final far = sleep(now.add(const Duration(minutes: 6)));
        expect(DashboardMath.lastNight(slack, now), same(slack));
        expect(DashboardMath.lastNight(far, now), isNull);
      },
    );
  });

  group('spent today', () {
    final totals = {
      'BDT': const PeriodTotals(incomeMinor: 5000000, expenseMinor: 25050),
      'USD': const PeriodTotals(incomeMinor: 0, expenseMinor: 1200),
    };

    test('the user\'s currency only', () {
      expect(DashboardMath.spentIn(totals, 'BDT'), 25050);
      expect(DashboardMath.spentIn(totals, 'USD'), 1200);
    });

    test('a currency with nothing spent is zero', () {
      expect(DashboardMath.spentIn(totals, 'EUR'), 0);
      expect(DashboardMath.spentIn(const {}, 'BDT'), 0);
    });

    test('income is not spending', () {
      expect(
        DashboardMath.spentIn({
          'BDT': const PeriodTotals(incomeMinor: 999, expenseMinor: 0),
        }, 'BDT'),
        0,
      );
    });
  });
}
