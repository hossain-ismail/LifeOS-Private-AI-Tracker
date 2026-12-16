import 'dart:io';
import 'dart:ui';

import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_executor.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';
import 'package:lifeos/features/ai/ask/domain/ask_result.dart';
import 'package:lifeos/features/ai/ask/domain/month_forecast.dart';
import 'package:lifeos/features/ai/ask/presentation/ask_answer.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "How much will be left at month end?"
void main() {
  CalendarDay dec(int d) => CalendarDay(2026, 12, d);
  Spend s(int day, int amount, {int month = 12}) =>
      (day: CalendarDay(2026, month, day), amountMinor: amount);

  group('the arithmetic', () {
    test('10 days of 100 a day, 21 days left', () {
      final f = MonthForecast.of([
        for (var d = 1; d <= 10; d++) s(d, 100),
      ], dec(10))!;
      expect(f.spentMinor, 1000);
      expect(f.perDayMinor, 100);
      expect(f.daysLeft, 21);
      expect(f.paceDays, 10);
      expect(f.projectedMinor, 1000 + 2100);
      expect(f.stillToSpendMinor, 2100);
      expect(f.oneOffs, 0);
    });

    test('rounds once at the end, not per day', () {
      // 100 over 3 days = 33.33 a day; 28 days left = 933.33.
      final f = MonthForecast.of([s(1, 100), s(3, 0)], dec(3))!;
      expect(f.projectedMinor, 100 + 933);
    });

    test('a big payment is spent but is not the daily pace', () {
      final f = MonthForecast.of([
        s(1, 15000),
        for (var d = 2; d <= 10; d++) s(d, 100),
      ], dec(10))!;
      expect(f.oneOffs, 1);
      expect(f.spentMinor, 15900);
      expect(f.perDayMinor, 90);
      expect(f.projectedMinor, 15900 + 1890);
    });

    test('exactly five times the usual is still usual', () {
      final f = MonthForecast.of([
        for (var d = 1; d <= 4; d++) s(d, 100),
        s(5, 500),
      ], dec(5))!;
      expect(f.oneOffs, 0);
    });

    test('with few payments none is called unusual', () {
      final f = MonthForecast.of([s(1, 100), s(2, 100), s(3, 9000)], dec(3))!;
      expect(f.oneOffs, 0);
    });

    test('last month feeds the pace but is not spent this month', () {
      final f = MonthForecast.of([
        for (var d = 20; d <= 30; d++) s(d, 100, month: 11),
        s(1, 100),
      ], dec(2))!;
      expect(f.spentMinor, 100);
      expect(f.paceDays, 13);
      expect(f.perDayMinor, (1200 / 13).round());
    });

    test('the pace looks back 30 days at most', () {
      final f = MonthForecast.of([
        s(1, 999999, month: 1),
        for (var d = 1; d <= 10; d++) s(d, 100),
      ], dec(10))!;
      expect(f.paceDays, 30);
      expect(f.perDayMinor, (1000 / 30).round());
    });

    test('what is older than the window does not feed the pace', () {
      final f = MonthForecast.of([
        s(1, 600, month: 1),
        s(9, 100),
        s(10, 100),
      ], dec(10))!;
      expect(f.perDayMinor, (200 / 30).round());
    });

    test('the usual payment of an even number is between the middle two', () {
      // Middle two are 100 and 300: usual 200, so 1100 is a one-off.
      final f = MonthForecast.of([
        s(1, 100),
        s(2, 100),
        s(3, 100),
        s(4, 300),
        s(5, 300),
        s(6, 1100),
      ], dec(6))!;
      expect(f.oneOffs, 1);
    });

    test('the same day of last year is not this month', () {
      final f = MonthForecast.of([
        (day: const CalendarDay(2025, 12, 5), amountMinor: 700),
        for (var d = 1; d <= 3; d++) s(d, 100),
      ], dec(3))!;
      expect(f.spentMinor, 300);
    });

    test('future-dated records are left out', () {
      final f = MonthForecast.of([
        for (var d = 1; d <= 3; d++) s(d, 100),
        s(25, 5000),
      ], dec(3))!;
      expect(f.spentMinor, 300);
      expect(f.perDayMinor, 100);
    });

    test('February and the last day of a month', () {
      final feb = MonthForecast.of([
        for (var d = 1; d <= 4; d++) s(d, 100, month: 2),
      ], const CalendarDay(2026, 2, 4))!;
      expect(feb.daysLeft, 24);
      final last = MonthForecast.of([
        for (var d = 29; d <= 31; d++) s(d, 100),
      ], dec(31))!;
      expect(last.daysLeft, 0);
      expect(last.projectedMinor, last.spentMinor);
    });

    test('too little to go on', () {
      expect(MonthForecast.of([], dec(10)), isNull);
      expect(MonthForecast.of([s(25, 100)], dec(10)), isNull);
      expect(MonthForecast.of([s(9, 100), s(10, 100)], dec(10)), isNull);
      expect(MonthForecast.of([s(8, 100)], dec(10)), isNotNull);
    });
  });

  group('the question', () {
    final parser = AskParser(
      AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
    );

    test('English, Bengali and Banglish', () {
      for (final q in [
        'how much will be left at month end?',
        'how much will I spend by the end of the month?',
        'at this rate how much will I spend?',
        'month end forecast',
        'এই গতিতে খরচ চললে মাস শেষে কত থাকবে?',
        'মাসের শেষে কত টাকা থাকবে?',
        'mas sheshe koto thakbe?',
      ]) {
        expect(parser.parse(q)?.tool, AskTool.monthForecast, reason: q);
      }
    });

    test('other questions are not forecasts', () {
      for (final q in [
        'how much did I spend this month?',
        'how much did I spend at the end of last month?',
        'how long did I work at the end of the month?',
        'what is my cash balance?',
        'গত মাস শেষে কত থাকবে?',
      ]) {
        expect(parser.parse(q)?.tool, isNot(AskTool.monthForecast), reason: q);
      }
    });

    test('"and last month?" after a forecast asks what was spent then', () {
      const forecast = AskQuery(tool: AskTool.monthForecast);
      final q = parser.followUp('and last month?', forecast)!;
      expect(q.tool, AskTool.expenseTotal);
      expect(q.period, AskPeriod.lastMonth);
      expect(
        parser.followUp('this month?', forecast)!.tool,
        AskTool.monthForecast,
      );
    });
  });

  group('the words of the answer', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say({int oneOffs = 0, int? left, int? budget}) =>
        AskAnswerFormatter(
              language: AppLanguage.english,
              currency: Currencies.bdt,
              today: dec(10),
              dayOf: (d) => dec(d.day),
              categories: const [],
              activities: const [],
            )
            .format(
              ForecastResult(
                query: const AskQuery(tool: AskTool.monthForecast),
                range: DayRange(dec(1), dec(31)),
                forecast: MonthForecast(
                  spentMinor: 100000,
                  perDayMinor: 10000,
                  projectedMinor: 310000,
                  daysLeft: 21,
                  paceDays: 10,
                  oneOffs: oneOffs,
                ),
                leftMinor: left,
                budgetMinor: budget,
              ),
            )
            .toString();

    test('plenty left, or short', () {
      expect(say(left: 50000), contains('about ৳500.'));
      expect(say(left: 50000), isNot(contains('short')));
      expect(say(left: -50000), contains('500 short'));
      expect(say(left: 0), isNot(contains('short')));
      expect(say(), contains('Add your account balances'));
    });
    test('over or under the budget', () {
      expect(say(budget: 300000), contains('100 over'));
      expect(say(budget: 400000), contains('900 to spare'));
      expect(say(budget: 310000), contains('to spare'));
      expect(say(), isNot(contains('budget')));
    });
    test('one-time payments are mentioned only when there are some', () {
      expect(say(), isNot(contains('one-time')));
      expect(say(oneOffs: 2), contains('one-time payments'));
    });
  });

  group('with accounts and budgets', () {
    final clock = UserClock(
      FakeTimezones(),
      'Asia/Dhaka',
      now: () => DateTime.utc(2026, 12, 10, 12),
    );
    Account account(
      String id,
      int opening, {
      bool archived = false,
      Currency? currency,
    }) => Account(
      id: id,
      name: id,
      type: AccountType.cash,
      currency: currency ?? Currencies.bdt,
      openingBalanceMinor: opening,
      archived: archived,
      sortOrder: 0,
    );
    var n = 0;
    Transaction spent(
      int day,
      int minor, {
      String account = 'a',
      TransactionType type = TransactionType.expense,
    }) => Transaction(
      id: 't${n++}',
      type: type,
      accountId: account,
      categoryId: 'c',
      amountMinor: minor,
      direction: null,
      note: null,
      transferGroupId: null,
      items: const [],
      occurredAt: DateTime.utc(2026, 12, day, 6),
      source: TransactionSource.manual,
    );
    final tenDays = [for (var d = 1; d <= 10; d++) spent(d, 100)];

    ForecastResult run({
      List<Account>? accounts,
      List<Transaction>? transactions,
      List<Budget> budgets = const [],
    }) => AskExecutor(
      AskData(
        transactions: transactions ?? tenDays,
        accounts: accounts ?? [account('a', 5000)],
        categories: const [],
        timeEntries: const [],
        activities: const [],
        health: const [],
        clock: clock,
        weekStart: DateTime.saturday,
        currency: Currencies.bdt,
        budgets: budgets,
      ),
    ).run(const AskQuery(tool: AskTool.monthForecast)) as ForecastResult;

    Budget budget(
      int minor, {
      String? category,
      BudgetPeriod period = BudgetPeriod.monthly,
      String currency = 'BDT',
    }) => Budget(
      id: 'b${n++}',
      categoryId: category,
      amountMinor: minor,
      period: period,
      currencyCode: currency,
      startDay: const CalendarDay(2026, 1, 1),
    );

    test('what will be left is the balance less what is still to come', () {
      // 5000 - 1000 spent = 4000 now; 2100 still to come.
      expect(run().leftMinor, 4000 - 2100);
    });

    test('archived and other-currency accounts are not counted', () {
      final r = run(
        accounts: [
          account('a', 5000),
          account('old', 100000, archived: true),
          account('usd', 100000, currency: Currencies.byCode('USD')!),
        ],
      );
      expect(r.leftMinor, 1900);
    });

    test('short when the money runs out', () {
      expect(run(accounts: [account('a', 1500)]).leftMinor, 500 - 2100);
    });

    test('with no money on record, nothing is said about what is left', () {
      expect(run(accounts: [account('a', 0)]).leftMinor, isNull);
      expect(run(accounts: const []).leftMinor, isNull);
    });

    test('income is not spending', () {
      final r = run(
        transactions: [
          ...tenDays,
          spent(5, 99999, type: TransactionType.income),
        ],
      );
      expect(r.forecast!.spentMinor, 1000);
      expect(r.leftMinor, 5000 + 99999 - 1000 - 2100);
    });

    test('only the monthly budget for everything is compared', () {
      final r = run(
        budgets: [
          budget(1, category: 'c'),
          budget(2, period: BudgetPeriod.weekly),
          budget(3, currency: 'USD'),
          budget(9000),
        ],
      );
      expect(r.budgetMinor, 9000);
      expect(run().budgetMinor, isNull);
    });
  });
}
