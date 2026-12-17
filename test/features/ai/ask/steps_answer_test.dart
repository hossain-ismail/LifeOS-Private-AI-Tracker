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
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/steps/domain/step_log.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "How many steps did I walk today?"
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  // Thursday 10 December 2026. Weeks start on Saturday: this one began on 5 Dec.
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  const today = CalendarDay(2026, 12, 10);

  StepLog log(Map<String, int> days, {int goal = 8000}) =>
      StepLog(days: days, goal: goal);
  // This week: Sat 5 to Thu 10. Last week: 28 Nov to 4 Dec.
  final days = {
    '2026-12-10': 3000,
    '2026-12-09': 9000,
    '2026-12-08': 6000,
    '2026-12-05': 1000,
    '2026-12-04': 2000,
    '2026-11-30': 4000,
    '2026-11-10': 5000,
  };

  StepsResult run(AskQuery q, StepLog? steps) => AskExecutor(
    AskData(
      transactions: const [],
      accounts: const [],
      categories: const [],
      timeEntries: const [],
      activities: const [],
      health: const [],
      clock: clock,
      weekStart: DateTime.saturday,
      currency: Currencies.bdt,
      steps: steps,
    ),
  ).run(q) as StepsResult;
  AskQuery ask(AskPeriod p, {AskAgg? agg, AskPeriod? compare}) => AskQuery(
    tool: AskTool.stepCount,
    period: p,
    agg: agg ?? AskAgg.total,
    compareTo: compare,
  );

  group('the question', () {
    test('steps in three languages', () {
      for (final text in [
        'How many steps have I walked today?',
        'আজ কত ধাপ হেঁটেছি?',
        'aj koto step hetesi?',
      ]) {
        expect(parser.parse(text)?.tool, AskTool.stepCount, reason: text);
      }
    });
    test('total, average and best day', () {
      expect(parser.parse('How many steps this week?')!.agg, AskAgg.total);
      expect(
        parser.parse('What was my average daily steps last month?')!.agg,
        AskAgg.avg,
      );
      expect(
        parser.parse('On which day did I walk the most?')!.agg,
        AskAgg.max,
      );
    });
    test('"is my walking increasing" is this week against last week', () {
      final q = parser.parse('Is my walking increasing compared to before?')!;
      expect(q.period, AskPeriod.thisWeek);
      expect(q.compareTo, AskPeriod.lastWeek);
    });
    test('distance, walking time, streaks and pace are not kept', () {
      for (final text in [
        'How many kilometres have I walked in total this week?',
        'How many minutes did I walk today?',
        'For how many days have I been walking regularly?',
        'At this pace, how many steps will I walk in a month?',
      ]) {
        expect(parser.parse(text)?.tool, AskTool.unsupported, reason: text);
      }
    });
  });

  group('the numbers', () {
    test('today, and a day with no count is zero', () {
      expect(run(ask(AskPeriod.today), log(days)).total, 3000);
      expect(run(ask(AskPeriod.yesterday), log(days)).total, 9000);
      expect(run(ask(AskPeriod.lastNight), log({'2026-12-01': 5})).total, 0);
    });
    test('this week and last week add their own days only', () {
      expect(run(ask(AskPeriod.thisWeek), log(days)).total, 19000);
      expect(run(ask(AskPeriod.lastWeek), log(days)).total, 6000);
    });
    test('the average counts only days that have steps', () {
      final r = run(ask(AskPeriod.thisWeek, agg: AskAgg.avg), log(days));
      expect(r.daysCounted, 4);
      expect(r.total ~/ r.daysCounted, 4750);
    });
    test('the best day', () {
      final r = run(ask(AskPeriod.thisWeek, agg: AskAgg.max), log(days));
      expect(r.bestDay, const CalendarDay(2026, 12, 9));
      expect(r.bestSteps, 9000);
    });
    test('two days with the same best count: the earlier one is named', () {
      final r = run(
        ask(AskPeriod.thisWeek, agg: AskAgg.max),
        log({'2026-12-06': 7000, '2026-12-08': 7000}),
      );
      expect(r.bestDay, const CalendarDay(2026, 12, 6));
    });
    test('compared with last week', () {
      final r = run(
        ask(AskPeriod.thisWeek, compare: AskPeriod.lastWeek),
        log(days),
      );
      expect(r.total, 19000);
      expect(r.compareTotal, 6000);
    });
    test('the goal is the one the user set', () {
      expect(run(ask(AskPeriod.today), log(days, goal: 5000)).goal, 5000);
    });
    test('nothing counted yet', () {
      expect(run(ask(AskPeriod.today), null).hasData, isFalse);
      expect(run(ask(AskPeriod.today), log({})).hasData, isFalse);
    });
  });

  group('the answer', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say(StepsResult r, {AppLanguage language = AppLanguage.english}) =>
        AskAnswerFormatter(
          language: language,
          currency: Currencies.bdt,
          today: today,
          dayOf: (d) => today,
          categories: const [],
          activities: const [],
        ).format(r).toString();

    test('today shows the steps and what is left of the goal', () {
      final t = say(run(ask(AskPeriod.today), log(days)));
      expect(t, startsWith('You walked 3,000 steps today.'));
      expect(t, contains('goal is 8,000 steps: 5,000 to go'));
    });
    test('a met goal says so', () {
      final t = say(run(ask(AskPeriod.yesterday), log(days)));
      // Yesterday is not today: no goal line.
      expect(t, isNot(contains('goal')));
      final today9 = run(ask(AskPeriod.today), log({'2026-12-10': 9000}));
      expect(say(today9), contains('goal of 8,000 steps is met'));
    });
    test('the exact goal counts as met', () {
      final r = run(ask(AskPeriod.today), log({'2026-12-10': 8000}));
      expect(say(r), contains('is met'));
      final under = run(ask(AskPeriod.today), log({'2026-12-10': 7999}));
      expect(say(under), contains('1 to go'));
    });
    test('the average says over how many days', () {
      final t = say(run(ask(AskPeriod.thisWeek, agg: AskAgg.avg), log(days)));
      expect(t, contains('about 4,750 steps a day'));
      expect(t, contains('over 4 days'));
    });
    test('the best day', () {
      final t = say(run(ask(AskPeriod.thisWeek, agg: AskAgg.max), log(days)));
      expect(t, contains('9,000'));
    });
    test('more, fewer and the same as before', () {
      final more = say(
        run(ask(AskPeriod.thisWeek, compare: AskPeriod.lastWeek), log(days)),
      );
      expect(more, contains('13,000 more than'));
      final less = say(
        run(ask(AskPeriod.lastWeek, compare: AskPeriod.thisWeek), log(days)),
      );
      expect(less, contains('13,000 fewer than'));
      final same = say(
        run(
          ask(AskPeriod.thisWeek, compare: AskPeriod.lastWeek),
          log({'2026-12-08': 5, '2026-12-01': 5}),
        ),
      );
      expect(same, contains('The same as'));
    });
    test('never counted says how to start', () {
      expect(
        say(run(ask(AskPeriod.today), null)),
        startsWith('No steps have been counted yet'),
      );
    });
    test('a period with no counted day says there are no records', () {
      expect(
        say(run(ask(AskPeriod.lastWeek), log({'2026-12-10': 5}))),
        contains('no records'.toLowerCase()),
      );
    });
    test('Bangla digits', () {
      Get.locale = const Locale('bn');
      final t = say(
        run(ask(AskPeriod.today), log(days)),
        language: AppLanguage.bengali,
      );
      expect(t, contains('৩,০০০'));
    });
  });
}
