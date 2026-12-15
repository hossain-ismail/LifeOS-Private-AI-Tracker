import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/budget_rules.dart';
import 'package:lifeos/features/finance/domain/budget_status.dart';
import 'package:lifeos/features/finance/domain/finance_rules.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/shared/format/number_text.dart';
import 'package:lifeos/shared/time/user_clock.dart';

void main() {
  final zones = TimezoneServiceImpl();
  final clock = UserClock(
    zones,
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 13, 10),
  );

  // 13 December 2026 is a Sunday.
  const sunday13 = CalendarDay(2026, 12, 13);

  PeriodRange month(CalendarDay day) => BudgetPeriods.containing(
    BudgetPeriod.monthly,
    day,
    clock,
    weekStart: DateTime.saturday,
  );

  PeriodRange week(CalendarDay day, int weekStart) => BudgetPeriods.containing(
    BudgetPeriod.weekly,
    day,
    clock,
    weekStart: weekStart,
  );

  group('calendar days know their weekday', () {
    test('13 December 2026 is a Sunday, 12 a Saturday', () {
      expect(sunday13.weekday, DateTime.sunday);
      expect(const CalendarDay(2026, 12, 12).weekday, DateTime.saturday);
    });

    test('the start of the week depends on the chosen first day', () {
      expect(
        sunday13.startOfWeek(DateTime.saturday),
        const CalendarDay(2026, 12, 12),
      );
      expect(
        sunday13.startOfWeek(DateTime.monday),
        const CalendarDay(2026, 12, 7),
      );
      expect(sunday13.startOfWeek(DateTime.sunday), sunday13);
      expect(
        sunday13.startOfWeek(DateTime.friday),
        const CalendarDay(2026, 12, 11),
      );
    });

    test('a day that is the first day is its own week start', () {
      for (var d = 1; d <= 7; d++) {
        final day = const CalendarDay(2026, 12, 1).addDays(d); // any 7 in a row
        expect(day.startOfWeek(day.weekday), day);
      }
    });

    test('every day of a week gives the same start', () {
      final start = const CalendarDay(2026, 12, 12);
      for (var i = 0; i < 7; i++) {
        expect(
          start.addDays(i).startOfWeek(DateTime.saturday),
          start,
          reason: 'day $i',
        );
      }
      expect(start.addDays(7).startOfWeek(DateTime.saturday), start.addDays(7));
    });

    test('a week can start in the previous month or year', () {
      expect(
        const CalendarDay(2027, 1, 1).startOfWeek(DateTime.saturday),
        const CalendarDay(2026, 12, 26),
      );
    });
  });

  group('a monthly period', () {
    test('runs from the 1st to the 1st of the next month', () {
      final r = month(sunday13);
      expect(r.start, const CalendarDay(2026, 12, 1));
      expect(r.endExclusive, const CalendarDay(2027, 1, 1));
      expect(r.totalDays, 31);
    });

    test('as moments it starts at Dhaka midnight, six hours before UTC', () {
      final r = month(sunday13);
      expect(r.startUtc, DateTime.utc(2026, 11, 30, 18));
      expect(r.endUtc, DateTime.utc(2026, 12, 31, 18));
    });

    test('February has 28 days, or 29 in a leap year', () {
      expect(month(const CalendarDay(2026, 2, 10)).totalDays, 28);
      expect(month(const CalendarDay(2028, 2, 10)).totalDays, 29);
    });

    test('the same month from any day in it', () {
      final first = month(const CalendarDay(2026, 12, 1));
      final last = month(const CalendarDay(2026, 12, 31));
      expect(first.start, last.start);
      expect(first.endExclusive, last.endExclusive);
    });

    test('contains its days but not the next month\'s first', () {
      final r = month(sunday13);
      expect(r.contains(const CalendarDay(2026, 12, 1)), isTrue);
      expect(r.contains(const CalendarDay(2026, 12, 31)), isTrue);
      expect(r.contains(const CalendarDay(2027, 1, 1)), isFalse);
      expect(r.contains(const CalendarDay(2026, 11, 30)), isFalse);
    });
  });

  group('a weekly period', () {
    test('Saturday to Friday when weeks start on Saturday', () {
      final r = week(sunday13, DateTime.saturday);
      expect(r.start, const CalendarDay(2026, 12, 12));
      expect(r.endExclusive, const CalendarDay(2026, 12, 19));
      expect(r.totalDays, 7);
    });

    test('Monday to Sunday when weeks start on Monday', () {
      final r = week(sunday13, DateTime.monday);
      expect(r.start, const CalendarDay(2026, 12, 7));
      expect(r.endExclusive, const CalendarDay(2026, 12, 14));
    });

    test('any first day works, always seven days', () {
      for (var first = 1; first <= 7; first++) {
        final r = week(sunday13, first);
        expect(r.start.weekday, first);
        expect(r.totalDays, 7);
        expect(r.contains(sunday13), isTrue);
      }
    });

    test('as moments it starts at Dhaka midnight', () {
      final r = week(sunday13, DateTime.saturday);
      expect(r.startUtc, DateTime.utc(2026, 12, 11, 18));
      expect(r.endUtc, DateTime.utc(2026, 12, 18, 18));
    });

    test('a week that crosses into a new year', () {
      final r = week(const CalendarDay(2027, 1, 1), DateTime.saturday);
      expect(r.start, const CalendarDay(2026, 12, 26));
      expect(r.endExclusive, const CalendarDay(2027, 1, 2));
    });
  });

  group('days gone in a period', () {
    test('the 13th of the month is day 13', () {
      expect(month(sunday13).daysElapsed(sunday13), 13);
    });

    test('the first day is day 1, the last is the whole month', () {
      final r = month(sunday13);
      expect(r.daysElapsed(const CalendarDay(2026, 12, 1)), 1);
      expect(r.daysElapsed(const CalendarDay(2026, 12, 31)), 31);
    });

    test('before the period nothing has gone, after it all has', () {
      final r = month(sunday13);
      expect(r.daysElapsed(const CalendarDay(2026, 11, 20)), 0);
      expect(r.daysElapsed(const CalendarDay(2027, 3, 1)), 31);
    });
  });

  group('the level of a budget', () {
    const limit = 10000;
    BudgetLevel level(int spent) => BudgetCalculator.levelOf(spent, limit);

    test('under 80% is fine', () {
      expect(level(0), BudgetLevel.ok);
      expect(level(7999), BudgetLevel.ok, reason: '79.99%');
    });

    test('exactly 80% is a warning, up to just under 100%', () {
      expect(level(8000), BudgetLevel.warning);
      expect(level(9999), BudgetLevel.warning, reason: '99.99%');
    });

    test('100% and more is over the limit', () {
      expect(level(10000), BudgetLevel.over);
      expect(level(10001), BudgetLevel.over);
      expect(level(50000), BudgetLevel.over);
    });

    test('works for limits that do not divide by 100', () {
      // 80% of 3 is 2.4: spending 2 is 66%, spending 3 is 100%.
      expect(BudgetCalculator.levelOf(2, 3), BudgetLevel.ok);
      expect(BudgetCalculator.levelOf(3, 3), BudgetLevel.over);
      // 80% of 7 is 5.6: 5 is under, 6 is over 80%.
      expect(BudgetCalculator.levelOf(5, 7), BudgetLevel.ok);
      expect(BudgetCalculator.levelOf(6, 7), BudgetLevel.warning);
    });

    test('a zero limit never warns', () {
      expect(BudgetCalculator.levelOf(500, 0), BudgetLevel.ok);
    });

    test('the biggest amounts do not overflow', () {
      expect(
        BudgetCalculator.levelOf(AmountParser.maxMinor, AmountParser.maxMinor),
        BudgetLevel.over,
      );
      expect(
        BudgetCalculator.levelOf(
          AmountParser.maxMinor - 1,
          AmountParser.maxMinor,
        ),
        BudgetLevel.warning,
      );
    });
  });

  group('the percent', () {
    test('is whole and rounded down', () {
      expect(BudgetCalculator.percentOf(7999, 10000), 79);
      expect(BudgetCalculator.percentOf(8000, 10000), 80);
      expect(BudgetCalculator.percentOf(1, 3), 33);
      expect(BudgetCalculator.percentOf(2, 3), 66);
    });

    test('can pass 100', () {
      expect(BudgetCalculator.percentOf(25000, 10000), 250);
    });

    test('is zero for no spending or no limit', () {
      expect(BudgetCalculator.percentOf(0, 10000), 0);
      expect(BudgetCalculator.percentOf(100, 0), 0);
    });
  });

  group('the status in a period', () {
    final budget = Budget(
      id: 'b',
      categoryId: null,
      amountMinor: 3000000,
      period: BudgetPeriod.monthly,
      currencyCode: 'BDT',
      startDay: const CalendarDay(2026, 12, 1),
    );

    BudgetStatus status(int spent, CalendarDay today) =>
        BudgetCalculator.status(budget, spent, month(today), today);

    test('carries the numbers', () {
      final s = status(1842000, sunday13);
      expect(s.spentMinor, 1842000);
      expect(s.limitMinor, 3000000);
      expect(s.remainingMinor, 1158000);
      expect(s.percent, 61);
      expect(s.level, BudgetLevel.ok);
      expect(s.daysElapsed, 13);
    });

    test('what is left goes below zero once over', () {
      final s = status(3500000, sunday13);
      expect(s.remainingMinor, -500000);
      expect(s.level, BudgetLevel.over);
    });

    test('the pace is the spending so far scaled to the whole period', () {
      // 1,000.00 in the first 10 days of a 30-day month is 3,000.00.
      final thirty = BudgetCalculator.status(
        budget,
        100000,
        month(const CalendarDay(2026, 11, 10)),
        const CalendarDay(2026, 11, 10),
      );
      expect(thirty.projectedMinor, 300000);
    });

    test('the pace is rounded to the nearest, not cut', () {
      // 2.00 on day 3 of a 31-day month is 20.666... for the month: 2067 to
      // the nearest paisa (cutting would give 2066).
      final s = BudgetCalculator.status(
        budget,
        200,
        month(const CalendarDay(2026, 12, 3)),
        const CalendarDay(2026, 12, 3),
      );
      expect(s.projectedMinor, 2067);
    });

    test('no pace in the first two days (too little to go on)', () {
      expect(
        status(500000, const CalendarDay(2026, 12, 1)).projectedMinor,
        isNull,
      );
      expect(
        status(500000, const CalendarDay(2026, 12, 2)).projectedMinor,
        isNull,
      );
      expect(
        status(500000, const CalendarDay(2026, 12, 3)).projectedMinor,
        isNotNull,
      );
    });

    test('no pace on the last day or for a period that is over', () {
      expect(
        status(500000, const CalendarDay(2026, 12, 31)).projectedMinor,
        isNull,
      );
      final past = BudgetCalculator.status(
        budget,
        500000,
        month(const CalendarDay(2026, 11, 10)),
        sunday13,
      );
      expect(past.projectedMinor, isNull, reason: 'November is over');
    });

    test('a week has a pace too', () {
      final r = week(sunday13, DateTime.saturday);
      final today = const CalendarDay(2026, 12, 14); // day 3 of the week
      final s = BudgetCalculator.status(budget, 30000, r, today);
      expect(s.daysElapsed, 3);
      expect(s.projectedMinor, 70000);
    });
  });

  group('crossing a threshold', () {
    int? idx(BudgetLevel? l) => l?.index;

    test('a purchase that reaches 80% is noticed', () {
      expect(
        BudgetCalculator.crossed(spentNow: 8000, addedMinor: 500, limit: 10000),
        BudgetLevel.warning,
      );
    });

    test('and one that reaches 100%', () {
      expect(
        BudgetCalculator.crossed(
          spentNow: 10000,
          addedMinor: 500,
          limit: 10000,
        ),
        BudgetLevel.over,
      );
    });

    test('staying in the same level is not noticed again', () {
      expect(
        BudgetCalculator.crossed(spentNow: 8500, addedMinor: 500, limit: 10000),
        isNull,
      );
      expect(
        BudgetCalculator.crossed(
          spentNow: 12000,
          addedMinor: 1000,
          limit: 10000,
        ),
        isNull,
      );
      expect(
        BudgetCalculator.crossed(spentNow: 7000, addedMinor: 100, limit: 10000),
        isNull,
      );
    });

    test('jumping two levels at once says the higher one', () {
      expect(
        idx(
          BudgetCalculator.crossed(
            spentNow: 12000,
            addedMinor: 5000,
            limit: 10000,
          ),
        ),
        BudgetLevel.over.index,
      );
    });

    test('exactly on the line counts as crossing it', () {
      expect(
        BudgetCalculator.crossed(spentNow: 8000, addedMinor: 1, limit: 10000),
        BudgetLevel.warning,
      );
      expect(
        BudgetCalculator.crossed(spentNow: 7999, addedMinor: 1, limit: 10000),
        isNull,
      );
    });
  });

  group('rules', () {
    test('a limit must be above zero and within the limit of the app', () {
      expect(BudgetRules.amountProblem(0), FinanceError.amountNotPositive);
      expect(BudgetRules.amountProblem(-1), FinanceError.amountNotPositive);
      expect(BudgetRules.amountProblem(1), isNull);
      expect(BudgetRules.amountProblem(AmountParser.maxMinor), isNull);
      expect(
        BudgetRules.amountProblem(AmountParser.maxMinor + 1),
        FinanceError.amountTooLarge,
      );
    });

    test(
      'two budgets clash only if category, period and currency all match',
      () {
        final b = Budget(
          id: 'b',
          categoryId: 'food',
          amountMinor: 100,
          period: BudgetPeriod.monthly,
          currencyCode: 'BDT',
          startDay: sunday13,
        );
        bool same({
          String? c = 'food',
          BudgetPeriod p = BudgetPeriod.monthly,
          String cur = 'BDT',
        }) => BudgetRules.sameTarget(
          b,
          categoryId: c,
          period: p,
          currencyCode: cur,
        );
        expect(same(), isTrue);
        expect(same(c: 'rent'), isFalse);
        expect(
          same(c: null),
          isFalse,
          reason: 'a total budget is another thing',
        );
        expect(same(p: BudgetPeriod.weekly), isFalse);
        expect(same(cur: 'USD'), isFalse);
      },
    );
  });
}
