import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/goals/domain/goal_math.dart';
import 'package:lifeos/features/goals/domain/goal_rules.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/format/number_text.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13); // a Sunday

GoalDraft draft({
  GoalMetric metric = GoalMetric.timeLogged,
  GoalPeriod period = GoalPeriod.weekly,
  int target = 600,
  String? category,
  String? currency,
}) => GoalDraft(
  metric: metric,
  period: period,
  target: target,
  startDay: today,
  categoryId: category,
  currencyCode: currency,
);

Goal goal({
  GoalMetric metric = GoalMetric.timeLogged,
  GoalPeriod period = GoalPeriod.weekly,
  String? category,
  String? currency,
}) => Goal(
  id: 'g',
  metric: metric,
  period: period,
  target: 600,
  categoryId: category,
  currencyCode: currency,
  startDay: today,
);

void main() {
  group('metrics', () {
    test('which part of the app each comes from', () {
      expect(GoalMetric.saving.module, GoalModule.money);
      expect(GoalMetric.timeLogged.module, GoalModule.time);
      expect(GoalMetric.sleep.module, GoalModule.health);
      expect(GoalMetric.exercise.module, GoalModule.health);
    });

    test('only saving is money; the rest are lengths of time', () {
      expect(GoalMetric.saving.isDuration, isFalse);
      for (final m in [
        GoalMetric.timeLogged,
        GoalMetric.sleep,
        GoalMetric.exercise,
      ]) {
        expect(m.isDuration, isTrue);
      }
    });
  });

  group('what a goal may be', () {
    test('a good one is fine', () {
      expect(GoalRules.problem(draft()), isNull);
      expect(
        GoalRules.problem(
          draft(metric: GoalMetric.saving, currency: 'BDT', target: 1000000),
        ),
        isNull,
      );
    });

    test('the target must be more than zero', () {
      expect(GoalRules.problem(draft(target: 0)), GoalsError.targetNotPositive);
      expect(
        GoalRules.problem(draft(target: -5)),
        GoalsError.targetNotPositive,
      );
      expect(GoalRules.problem(draft(target: 1)), isNull);
    });

    test('a length of time cannot be more than the period has', () {
      expect(
        GoalRules.problem(draft(period: GoalPeriod.daily, target: 1440)),
        isNull,
      );
      expect(
        GoalRules.problem(draft(period: GoalPeriod.daily, target: 1441)),
        GoalsError.targetTooLarge,
      );
      expect(
        GoalRules.problem(draft(period: GoalPeriod.weekly, target: 10080)),
        isNull,
      );
      expect(
        GoalRules.problem(draft(period: GoalPeriod.weekly, target: 10081)),
        GoalsError.targetTooLarge,
      );
      expect(
        GoalRules.problem(draft(period: GoalPeriod.monthly, target: 44640)),
        isNull,
      );
      expect(
        GoalRules.problem(draft(period: GoalPeriod.monthly, target: 44641)),
        GoalsError.targetTooLarge,
      );
    });

    test('saving may be up to the biggest amount the app handles', () {
      expect(
        GoalRules.problem(
          draft(
            metric: GoalMetric.saving,
            currency: 'BDT',
            target: AmountParser.maxMinor,
          ),
        ),
        isNull,
      );
      expect(
        GoalRules.problem(
          draft(
            metric: GoalMetric.saving,
            currency: 'BDT',
            target: AmountParser.maxMinor + 1,
          ),
        ),
        GoalsError.targetTooLarge,
      );
    });

    test('only time goals may name a category', () {
      expect(GoalRules.problem(draft(category: 'c1')), isNull);
      expect(
        GoalRules.problem(draft(metric: GoalMetric.sleep, category: 'c1')),
        GoalsError.categoryNotAllowed,
      );
      expect(
        GoalRules.problem(
          draft(metric: GoalMetric.saving, currency: 'BDT', category: 'c1'),
        ),
        GoalsError.categoryNotAllowed,
      );
    });

    test('a saving goal needs its currency', () {
      expect(
        GoalRules.problem(draft(metric: GoalMetric.saving)),
        GoalsError.currencyMissing,
      );
    });

    test('the same thing in the same period is one goal', () {
      final g = goal(category: 'c1');
      expect(GoalRules.sameTarget(g, draft(category: 'c1')), isTrue);
      expect(GoalRules.sameTarget(g, draft(category: 'c2')), isFalse);
      expect(
        GoalRules.sameTarget(g, draft()),
        isFalse,
        reason: 'all categories is different',
      );
      expect(
        GoalRules.sameTarget(
          g,
          draft(category: 'c1', period: GoalPeriod.daily),
        ),
        isFalse,
      );
      expect(GoalRules.sameTarget(g, draft(metric: GoalMetric.sleep)), isFalse);
      final money = goal(metric: GoalMetric.saving, currency: 'BDT');
      expect(
        GoalRules.sameTarget(
          money,
          draft(metric: GoalMetric.saving, currency: 'BDT'),
        ),
        isTrue,
      );
      expect(
        GoalRules.sameTarget(
          money,
          draft(metric: GoalMetric.saving, currency: 'USD'),
        ),
        isFalse,
      );
    });
  });

  group('the period that holds a day', () {
    final clock = UserClock(
      TimezoneServiceImpl(),
      'Asia/Dhaka',
      now: () => DateTime.utc(2026, 12, 13, 10),
    );

    test('a day is itself', () {
      final r = GoalRules.rangeOf(
        GoalPeriod.daily,
        today,
        clock,
        weekStart: DateTime.saturday,
      );
      expect(r.start, today);
      expect(r.endExclusive, today.addDays(1));
      expect(r.startUtc, DateTime.utc(2026, 12, 12, 18));
      expect(r.endUtc, DateTime.utc(2026, 12, 13, 18));
    });

    test('a week follows the first day the user chose', () {
      final sat = GoalRules.rangeOf(
        GoalPeriod.weekly,
        today,
        clock,
        weekStart: DateTime.saturday,
      );
      expect(sat.start, const CalendarDay(2026, 12, 12));
      expect(sat.endExclusive, const CalendarDay(2026, 12, 19));
      final mon = GoalRules.rangeOf(
        GoalPeriod.weekly,
        today,
        clock,
        weekStart: DateTime.monday,
      );
      expect(mon.start, const CalendarDay(2026, 12, 7));
      expect(mon.endExclusive, const CalendarDay(2026, 12, 14));
    });

    test('a month is the calendar month', () {
      final r = GoalRules.rangeOf(
        GoalPeriod.monthly,
        today,
        clock,
        weekStart: DateTime.saturday,
      );
      expect(r.start, const CalendarDay(2026, 12, 1));
      expect(r.endExclusive, const CalendarDay(2027, 1, 1));
      expect(r.totalDays, 31);
    });

    test('the last day of a month and the first of a year', () {
      final r = GoalRules.rangeOf(
        GoalPeriod.monthly,
        const CalendarDay(2026, 12, 31),
        clock,
        weekStart: DateTime.saturday,
      );
      expect(r.contains(const CalendarDay(2026, 12, 31)), isTrue);
      expect(r.contains(const CalendarDay(2027, 1, 1)), isFalse);
    });
  });

  group('how far along', () {
    test('half way', () {
      const s = GoalStatus(target: 600, done: 300);
      expect(
        [s.percent, s.fraction, s.remaining, s.met],
        [50, 0.5, 300, false],
      );
    });

    test('percent rounds down; 99.9% is not met', () {
      const s = GoalStatus(target: 1000, done: 999);
      expect([s.percent, s.met, s.remaining], [99, false, 1]);
    });

    test('met exactly, and passed (shown as it is, the bar stays full)', () {
      const exact = GoalStatus(target: 600, done: 600);
      expect([exact.percent, exact.met, exact.remaining], [100, true, 0]);
      const over = GoalStatus(target: 600, done: 900);
      expect(
        [over.percent, over.fraction, over.remaining, over.met],
        [150, 1.0, 0, true],
      );
    });

    test(
      'nothing done, and a negative amount saved (spent more than earned)',
      () {
        const none = GoalStatus(target: 600, done: 0);
        expect([none.percent, none.fraction, none.met], [0, 0, false]);
        const debt = GoalStatus(target: 600, done: -500);
        expect(
          [debt.percent, debt.fraction, debt.met, debt.remaining],
          [0, 0, false, 1100],
        );
      },
    );
  });

  group('what the period reached', () {
    test('saved: income minus spending, in one currency', () {
      final totals = {
        'BDT': const PeriodTotals(incomeMinor: 5000000, expenseMinor: 1500000),
        'USD': const PeriodTotals(incomeMinor: 100, expenseMinor: 9000),
      };
      expect(GoalMath.saved(totals, 'BDT'), 3500000);
      expect(GoalMath.saved(totals, 'USD'), -8900, reason: 'can be negative');
      expect(GoalMath.saved(totals, 'EUR'), 0);
      expect(GoalMath.saved(const {}, 'BDT'), 0);
    });

    TimeEntry entry(String cat, int minutes) => TimeEntry(
      id: '$cat$minutes',
      categoryId: cat,
      topic: '',
      minutes: minutes,
      day: today,
      note: null,
    );

    test('time logged: everything, or one category', () {
      final list = [entry('a', 60), entry('b', 30), entry('a', 15)];
      expect(GoalMath.minutesLogged(list), 105);
      expect(GoalMath.minutesLogged(list, categoryId: 'a'), 75);
      expect(GoalMath.minutesLogged(list, categoryId: 'zz'), 0);
      expect(GoalMath.minutesLogged(const []), 0);
    });

    test('sleep and exercise count only their own kind', () {
      final end = DateTime.utc(2026, 12, 13, 1);
      final records = <HealthRecord>[
        SleepRecord(
          id: 's1',
          note: null,
          startAt: end.subtract(const Duration(hours: 7)),
          endAt: end,
        ),
        SleepRecord(
          id: 's2',
          note: null,
          startAt: end.subtract(const Duration(hours: 1)),
          endAt: end,
        ),
        ExerciseRecord(
          id: 'e1',
          recordedAt: end,
          note: null,
          activity: Activity.walking,
          minutes: 45,
          intensity: Intensity.moderate,
        ),
        BpRecord(
          id: 'b',
          recordedAt: end,
          note: null,
          systolic: 120,
          diastolic: 80,
        ),
      ];
      expect(GoalMath.minutesSlept(records), 480);
      expect(GoalMath.minutesExercised(records), 45);
      expect(GoalMath.minutesSlept(const []), 0);
    });
  });
}
