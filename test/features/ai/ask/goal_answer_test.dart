import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/features/ai/ask/domain/ask_executor.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';
import 'package:lifeos/features/ai/ask/domain/ask_result.dart';
import 'package:lifeos/features/ai/ask/presentation/ask_answer.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "Did I reach my goal?"
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  // Thursday 10 December 2026. Weeks start on Saturday: this one began 5 Dec.
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  const study = ActivityCategory(
    id: 'k-learning',
    systemKey: 'learning',
    name: null,
    iconKey: 'x',
    colorValue: 0,
    archived: false,
    sortOrder: 0,
  );
  var n = 0;
  Goal goal(
    GoalMetric m,
    int target, {
    GoalPeriod p = GoalPeriod.weekly,
    String? cat,
    String? code,
    CalendarDay start = const CalendarDay(2026, 1, 1),
  }) => Goal(
    id: 'g${n++}',
    metric: m,
    period: p,
    target: target,
    categoryId: cat,
    currencyCode: code,
    startDay: start,
  );
  TimeEntry logged(String cat, int day, int minutes, {int month = 12}) =>
      TimeEntry(
        id: 'e${n++}',
        categoryId: cat,
        topic: '',
        minutes: minutes,
        day: CalendarDay(2026, month, day),
        note: null,
      );
  Transaction money(TransactionType t, int day, int minor, {int m = 12}) =>
      Transaction(
        id: 't${n++}',
        type: t,
        accountId: 'a',
        categoryId: null,
        amountMinor: minor,
        direction: null,
        occurredAt: DateTime.utc(2026, m, day, 6),
        note: null,
        transferGroupId: null,
        source: TransactionSource.manual,
        items: const [],
      );
  SleepRecord night(int day, int minutes) => SleepRecord(
    id: 's${n++}',
    note: null,
    startAt: DateTime.utc(
      2026,
      12,
      day,
      6,
    ).subtract(Duration(minutes: minutes)),
    endAt: DateTime.utc(2026, 12, day, 6),
  );
  ExerciseRecord workout(int day, int minutes) => ExerciseRecord(
    id: 'x${n++}',
    recordedAt: DateTime.utc(2026, 12, day, 6),
    note: null,
    activity: Activity.walking,
    minutes: minutes,
    intensity: Intensity.light,
  );

  final account = Account(
    id: 'a',
    name: 'a',
    type: AccountType.cash,
    currency: Currencies.bdt,
    openingBalanceMinor: 0,
    archived: false,
    sortOrder: 0,
  );

  GoalsResult run(AskQuery q, List<Goal> goals) => AskExecutor(
    AskData(
      transactions: [
        money(TransactionType.income, 7, 500000),
        money(TransactionType.expense, 8, 120000),
        money(TransactionType.income, 1, 9000000), // earlier in the month
        money(TransactionType.income, 20, 777, m: 11),
      ],
      accounts: [account],
      categories: const [],
      timeEntries: [
        logged('k-learning', 6, 90),
        logged('k-learning', 9, 60),
        logged('k-work', 9, 300),
        logged('k-learning', 3, 1000), // last week
      ],
      activities: const [study],
      health: [night(9, 420), night(10, 480), night(2, 600), workout(8, 30)],
      clock: clock,
      weekStart: DateTime.saturday,
      currency: Currencies.bdt,
      goals: goals,
    ),
  ).run(q) as GoalsResult;
  const ask = AskQuery(tool: AskTool.goalProgress, period: AskPeriod.thisWeek);

  test('the question is understood in three languages', () {
    for (final text in [
      'Did I reach my goal this week?',
      'আমি কি এই সপ্তাহের লক্ষ্য পূরণ করেছি?',
      'ami ki goal puron korte perechi?',
    ]) {
      expect(parser.parse(text)?.tool, AskTool.goalProgress, reason: text);
    }
  });

  group('the numbers', () {
    test('time logged this week, all categories', () {
      final l = run(ask, [goal(GoalMetric.timeLogged, 600)]).lines.single;
      expect(l.done, 450);
      expect(l.percent, 75);
      expect(l.met, isFalse);
      expect(l.remaining, 150);
    });
    test('a category goal counts only that category', () {
      final l = run(ask, [
        goal(GoalMetric.timeLogged, 120, cat: 'k-learning'),
      ]).lines.single;
      expect(l.done, 150);
      expect(l.met, isTrue);
      expect(l.remaining, 0);
      expect(l.activity, study);
    });
    test('a goal reached exactly counts as met', () {
      expect(
        run(ask, [goal(GoalMetric.timeLogged, 450)]).lines.single.met,
        isTrue,
      );
      expect(
        run(ask, [goal(GoalMetric.timeLogged, 451)]).lines.single.met,
        isFalse,
      );
    });
    test('saving is income minus spending in the goal period', () {
      final week = run(ask, [
        goal(GoalMetric.saving, 1000000, code: 'BDT'),
      ]).lines.single;
      expect(week.done, 380000);
      final month = run(ask, [
        goal(GoalMetric.saving, 1000000, p: GoalPeriod.monthly, code: 'BDT'),
      ]).lines.single;
      expect(month.done, 9380000);
      expect(month.met, isTrue);
    });
    test('a saving goal in another currency counts nothing here', () {
      final l = run(ask, [
        goal(GoalMetric.saving, 1000, code: 'USD'),
      ]).lines.single;
      expect(l.done, 0);
    });
    test('sleep and exercise goals', () {
      final sleep = run(ask, [goal(GoalMetric.sleep, 3000)]).lines.single;
      expect(sleep.done, 900);
      final ex = run(ask, [goal(GoalMetric.exercise, 100)]).lines.single;
      expect(ex.done, 30);
    });
    test('a daily goal is about today only', () {
      final l = run(ask, [
        goal(GoalMetric.sleep, 480, p: GoalPeriod.daily),
      ]).lines.single;
      expect(l.done, 480);
      expect(l.met, isTrue);
    });
    test('last week is judged on last week', () {
      final l = run(
        const AskQuery(tool: AskTool.goalProgress, period: AskPeriod.lastWeek),
        [goal(GoalMetric.timeLogged, 600, cat: 'k-learning')],
      ).lines.single;
      expect(l.done, 1000);
    });
    test('a goal set after the period does not apply to it', () {
      final r = run(
        const AskQuery(tool: AskTool.goalProgress, period: AskPeriod.lastWeek),
        [
          goal(
            GoalMetric.timeLogged,
            600,
            start: const CalendarDay(2026, 12, 8),
          ),
        ],
      );
      expect(r.lines, isEmpty);
    });
    test('money questions show saving goals, time questions the others', () {
      final both = [
        goal(GoalMetric.saving, 1000, code: 'BDT'),
        goal(GoalMetric.timeLogged, 60),
      ];
      expect(
        run(
          const AskQuery(tool: AskTool.goalProgress, module: 'money'),
          both,
        ).lines.single.metric,
        GoalMetric.saving,
      );
      expect(
        run(
          const AskQuery(tool: AskTool.goalProgress, module: 'time'),
          both,
        ).lines.single.metric,
        GoalMetric.timeLogged,
      );
      expect(run(ask, both).lines.length, 2);
    });
    test('a week that runs into next month still judges this month', () {
      // Wednesday 30 December: this week ends on 1 January.
      final late = UserClock(
        FakeTimezones(),
        'Asia/Dhaka',
        now: () => DateTime.utc(2026, 12, 30, 12),
      );
      final r = AskExecutor(
        AskData(
          transactions: [money(TransactionType.income, 29, 4000)],
          accounts: [account],
          categories: const [],
          timeEntries: const [],
          activities: const [],
          health: const [],
          clock: late,
          weekStart: DateTime.saturday,
          currency: Currencies.bdt,
          goals: [
            goal(GoalMetric.saving, 10000, p: GoalPeriod.monthly, code: 'BDT'),
          ],
        ),
      ).run(ask) as GoalsResult;
      expect(r.lines.single.done, 4000);
    });
    test('no goals gives an empty result', () {
      expect(run(ask, []).lines, isEmpty);
    });
  });

  group('the answer', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say(GoalsResult r, {AppLanguage language = AppLanguage.english}) =>
        AskAnswerFormatter(
          language: language,
          currency: Currencies.bdt,
          today: const CalendarDay(2026, 12, 10),
          dayOf: (d) => const CalendarDay(2026, 12, 10),
          categories: const [],
          activities: const [study],
        ).format(r).toString();

    test('how many are met, and each goal with what is left', () {
      final t = say(
        run(ask, [
          goal(GoalMetric.timeLogged, 600),
          goal(GoalMetric.timeLogged, 120, cat: 'k-learning'),
        ]),
      );
      expect(t, startsWith('1 of 2 goals met'));
      expect(t, contains('Every week'));
      expect(t, contains('(75%)'));
      expect(t, contains('to go'));
      expect(t, contains('goal met'));
    });
    test('saving goals show money', () {
      final t = say(run(ask, [goal(GoalMetric.saving, 1000000, code: 'BDT')]));
      expect(t, contains('৳3,800 / ৳10,000'));
    });
    test('spending more than earned says so, not a negative percent', () {
      final r = AskExecutor(
        AskData(
          transactions: [money(TransactionType.expense, 8, 5000)],
          accounts: [account],
          categories: const [],
          timeEntries: const [],
          activities: const [],
          health: const [],
          clock: clock,
          weekStart: DateTime.saturday,
          currency: Currencies.bdt,
          goals: [goal(GoalMetric.saving, 100000, code: 'BDT')],
        ),
      ).run(ask) as GoalsResult;
      expect(r.lines.single.percent, 0);
      expect(say(r), contains('You spent more than you earned'));
    });
    test('no goals says so', () {
      expect(say(run(ask, [])), startsWith('No goals yet'));
    });
    test('Bangla', () {
      Get.locale = const Locale('bn');
      final t = say(
        run(ask, [goal(GoalMetric.timeLogged, 600)]),
        language: AppLanguage.bengali,
      );
      expect(t, contains('প্রতি সপ্তাহে'));
      expect(t, contains('৭৫%'));
    });
  });
}
