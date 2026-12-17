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
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/budget_status.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "Am I within my budget?"
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  // 10 December 2026, Thursday.
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  const food = Category(
    id: 'c-food',
    systemKey: 'food',
    name: null,
    type: CategoryType.expense,
    iconKey: 'x',
    colorValue: 0,
    archived: false,
    sortOrder: 0,
  );
  const fun = Category(
    id: 'c-fun',
    systemKey: 'entertainment',
    name: null,
    type: CategoryType.expense,
    iconKey: 'x',
    colorValue: 0,
    archived: false,
    sortOrder: 1,
  );
  var n = 0;
  Transaction spent(String cat, int month, int day, int minor) => Transaction(
    id: 't${n++}',
    type: TransactionType.expense,
    accountId: 'a',
    categoryId: cat,
    amountMinor: minor,
    direction: null,
    occurredAt: DateTime.utc(2026, month, day, 6),
    note: null,
    transferGroupId: null,
    source: TransactionSource.manual,
    items: const [],
  );
  Budget budget(
    int limit, {
    String? cat,
    BudgetPeriod period = BudgetPeriod.monthly,
    CalendarDay start = const CalendarDay(2026, 1, 1),
    String code = 'BDT',
  }) => Budget(
    id: 'b${n++}',
    categoryId: cat,
    amountMinor: limit,
    period: period,
    currencyCode: code,
    startDay: start,
  );

  BudgetResult run(
    AskQuery q,
    List<Budget> budgets, {
    List<Transaction>? transactions,
  }) => AskExecutor(
    AskData(
      transactions:
          transactions ??
          [
            spent('c-food', 12, 2, 300000),
            spent('c-fun', 12, 3, 100000),
            spent('c-food', 11, 20, 900000),
          ],
      accounts: const [],
      categories: const [food, fun],
      timeEntries: const [],
      activities: const [],
      health: const [],
      clock: clock,
      weekStart: DateTime.saturday,
      currency: Currencies.bdt,
      budgets: budgets,
    ),
  ).run(q) as BudgetResult;
  const thisMonth = AskQuery(tool: AskTool.budgetStatus);

  test('the question is understood in three languages', () {
    for (final text in [
      'Am I within my budget this month?',
      'আমি কি এই মাসের বাজেটের ভেতরে আছি?',
      'ami ki budget er moddhe achi?',
    ]) {
      expect(parser.parse(text)?.tool, AskTool.budgetStatus, reason: text);
    }
  });

  group('the numbers', () {
    test('spent, percent and what is left, for all spending', () {
      final l = run(thisMonth, [budget(1000000)]).lines.single;
      expect(l.category, isNull);
      expect(l.spentMinor, 400000);
      expect(l.limitMinor, 1000000);
      expect(l.percent, 40);
      expect(l.remainingMinor, 600000);
      expect(l.level, BudgetLevel.ok);
    });
    test('last month is judged on last month, not this one', () {
      final l = run(
        const AskQuery(tool: AskTool.budgetStatus, period: AskPeriod.lastMonth),
        [budget(1000000)],
      ).lines.single;
      expect(l.spentMinor, 900000);
      expect(l.level, BudgetLevel.warning);
    });
    test('over the limit is negative remaining', () {
      final l = run(thisMonth, [budget(350000)]).lines.single;
      expect(l.level, BudgetLevel.over);
      expect(l.remainingMinor, -50000);
    });
    test('a category budget counts only that category', () {
      final r = run(thisMonth, [budget(500000, cat: 'c-fun')]);
      expect(r.lines.single.category!.id, 'c-fun');
      expect(r.lines.single.spentMinor, 100000);
    });
    test('asking about one category shows only its budget', () {
      final r = run(
        const AskQuery(tool: AskTool.budgetStatus, category: 'Food'),
        [
          budget(1000000),
          budget(500000, cat: 'c-food'),
          budget(1, cat: 'c-fun'),
        ],
      );
      expect(r.lines.map((l) => l.category!.id), ['c-food']);
    });
    test('the budget on everything comes first', () {
      final r = run(thisMonth, [budget(500000, cat: 'c-fun'), budget(1000000)]);
      expect(r.lines.first.category, isNull);
      expect(r.lines.length, 2);
    });
    test(
      'weekly budgets answer week questions, monthly ones month questions',
      () {
        final both = [
          budget(1000000),
          budget(200000, period: BudgetPeriod.weekly),
        ];
        final week = run(
          const AskQuery(
            tool: AskTool.budgetStatus,
            period: AskPeriod.thisWeek,
          ),
          both,
        );
        expect(week.lines.single.limitMinor, 200000);
        expect(run(thisMonth, both).lines.single.limitMinor, 1000000);
      },
    );
    test('a budget set after the period does not apply to it', () {
      final r = run(
        const AskQuery(tool: AskTool.budgetStatus, period: AskPeriod.lastMonth),
        [budget(1000000, start: const CalendarDay(2026, 12, 1))],
      );
      expect(r.lines, isEmpty);
    });
    test('a budget in another currency is not mixed in', () {
      expect(run(thisMonth, [budget(1000000, code: 'USD')]).lines, isEmpty);
    });
    test('an unknown category name is reported, not answered with zero', () {
      final r = AskExecutor(
        AskData(
          transactions: const [],
          accounts: const [],
          categories: const [food],
          timeEntries: const [],
          activities: const [],
          health: const [],
          clock: clock,
          weekStart: DateTime.saturday,
          currency: Currencies.bdt,
        ),
      ).run(const AskQuery(tool: AskTool.budgetStatus, category: 'Coffee'));
      expect(r, isA<UnknownName>());
    });
  });

  group('the answer', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say(BudgetResult r, {AppLanguage language = AppLanguage.english}) =>
        AskAnswerFormatter(
          language: language,
          currency: Currencies.bdt,
          today: const CalendarDay(2026, 12, 10),
          dayOf: (d) => const CalendarDay(2026, 12, 10),
          categories: const [food, fun],
          activities: const [],
        ).format(r).toString();

    test('within the budget', () {
      final t = say(run(thisMonth, [budget(1000000)]));
      expect(t, startsWith('Yes, you are within your budget'));
      expect(t, contains('৳4,000 / ৳10,000'));
      expect(t, contains('40% used'));
      expect(t, contains('৳6,000 left'));
    });
    test('nearly at the limit', () {
      final t = say(run(thisMonth, [budget(450000)]));
      expect(t, startsWith('You are within your budget'));
      expect(t, contains('nearly at the limit'));
    });
    test('over, and by how much', () {
      final t = say(run(thisMonth, [budget(350000)]));
      expect(t, startsWith('No, you are over a budget'));
      expect(t, contains('৳500 over'));
    });
    test('no budget set says so', () {
      expect(say(run(thisMonth, [])), startsWith('No budgets yet'));
    });
    test('Bangla digits and words', () {
      Get.locale = const Locale('bn');
      final t = say(
        run(thisMonth, [budget(1000000)]),
        language: AppLanguage.bengali,
      );
      expect(t, contains('হ্যাঁ'));
      expect(t, contains('৪০%'));
    });
  });
}
