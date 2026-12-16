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
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "Where is it going?" and "why is this month higher than last?"
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );

  group('the question', () {
    test('where time and money are going is a breakdown', () {
      for (final q in [
        'Where is my time going?',
        'আমার সময় কোথায় যাচ্ছে?',
        'amar shomoy kothay jacche',
      ]) {
        expect(parser.parse(q)?.tool, AskTool.timeBreakdown, reason: q);
      }
      for (final q in ['where is my money going?', 'টাকা কোথায় যাচ্ছে?']) {
        expect(parser.parse(q)?.tool, AskTool.expenseBreakdown, reason: q);
      }
    });
    test('why the spending changed', () {
      for (final q in [
        'Why is this month higher than last?',
        'why did I spend more this month?',
        'why did I spend more than last month?',
        'এই মাসে খরচ বেশি কেন?',
        'ei mase khoroch beshi keno',
      ]) {
        final query = parser.parse(q);
        expect(query?.tool, AskTool.spendChange, reason: q);
        expect(query?.period, AskPeriod.thisMonth, reason: q);
      }
      expect(
        parser.parse('why did I spend so much last month?')?.period,
        AskPeriod.lastMonth,
      );
      expect(parser.parse('why is food higher this month?')?.category, 'Food');
    });
    test('a why about health or time is not about money', () {
      for (final q in [
        'why is my weight higher this month?',
        'why did I sleep less this week?',
        'why did I work more this month?',
        'why is the sky blue?',
      ]) {
        expect(parser.parse(q)?.tool, isNot(AskTool.spendChange), reason: q);
      }
    });
  });

  // Thursday 10 December 2026.
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  Category category(String id) => Category(
    id: id,
    systemKey: null,
    name: id,
    type: CategoryType.expense,
    iconKey: 'x',
    colorValue: 0,
    archived: false,
    sortOrder: 0,
  );
  var n = 0;
  Transaction spent(
    int month,
    int day,
    String cat,
    int minor, [
    String? note,
  ]) => Transaction(
    id: 't${n++}',
    type: TransactionType.expense,
    accountId: 'a',
    categoryId: cat,
    amountMinor: minor,
    direction: null,
    occurredAt: DateTime.utc(2026, month, day, 6),
    note: note,
    transferGroupId: null,
    source: TransactionSource.manual,
    items: const [],
  );

  ChangeResult run(
    List<Transaction> transactions, [
    AskPeriod period = AskPeriod.thisMonth,
  ]) => AskExecutor(
    AskData(
      transactions: transactions,
      accounts: const [],
      categories: [for (final c in 'ABCDE'.split('')) category(c)],
      timeEntries: const [],
      activities: const [],
      health: const [],
      clock: clock,
      weekStart: DateTime.saturday,
      currency: Currencies.bdt,
    ),
  ).run(AskQuery(tool: AskTool.spendChange, period: period)) as ChangeResult;

  group('the comparison', () {
    test('this month so far against the same days of last month', () {
      final r = run([
        spent(12, 1, 'A', 30000),
        spent(12, 10, 'B', 20000),
        spent(11, 10, 'A', 10000),
        // Day 11 of last month is past "the same days".
        spent(11, 11, 'A', 99000),
      ]);
      expect((r.nowMinor, r.beforeMinor, r.partial), (50000, 10000, true));
    });
    test('a finished month against the whole month before', () {
      final r = run([
        spent(11, 30, 'A', 500),
        spent(10, 31, 'A', 200),
        spent(10, 1, 'A', 100),
        spent(9, 30, 'A', 7),
        spent(12, 1, 'A', 9),
      ], AskPeriod.lastMonth);
      expect((r.nowMinor, r.beforeMinor, r.partial), (500, 300, false));
    });
    test('this week against the same days of last week', () {
      // The week began Saturday 5 December; six days so far.
      final r = run([
        spent(12, 5, 'A', 100),
        spent(11, 28, 'A', 40),
        spent(12, 3, 'A', 2),
        spent(12, 4, 'A', 1000),
      ], AskPeriod.thisWeek);
      expect((r.nowMinor, r.beforeMinor), (100, 42));
    });
    test('only categories that moved the same way, the biggest first', () {
      final r = run([
        spent(12, 1, 'A', 100),
        spent(12, 1, 'B', 900),
        spent(12, 1, 'C', 500),
        spent(12, 1, 'D', 300),
        spent(11, 1, 'A', 50),
        spent(11, 1, 'E', 400),
      ]);
      expect([for (final x in r.rows) x.category!.id], ['B', 'C', 'D']);
      expect(r.biggest!.amountMinor, 900);
    });
    test('when spending fell, the categories that fell', () {
      final r = run([
        spent(12, 1, 'A', 10),
        spent(12, 1, 'B', 100),
        spent(11, 1, 'A', 900),
        spent(11, 1, 'B', 40),
      ]);
      expect([for (final x in r.rows) x.category!.id], ['A']);
    });
  });

  group('the words', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say(List<Transaction> t) => AskAnswerFormatter(
      language: AppLanguage.english,
      currency: Currencies.bdt,
      today: const CalendarDay(2026, 12, 10),
      dayOf: clock.dayOf,
      categories: const [],
      activities: const [],
    ).format(run(t)).toString();

    test('more, with the categories and the biggest expense', () {
      final text = say([
        spent(12, 2, 'A', 30000, 'Shoes'),
        spent(11, 2, 'A', 10000),
      ]);
      expect(text, contains('৳300 this month and ৳100 the time before'));
      expect(text, contains('200 more'));
      expect(text, contains('A: +৳200 (৳300, was ৳100)'));
      expect(text, contains('Biggest single expense: ৳300 · Shoes'));
      expect(text, contains('same number of days'));
    });
    test('less, the same, and nothing to compare with', () {
      final less = say([spent(12, 2, 'A', 100), spent(11, 2, 'A', 300)]);
      expect(less, contains('2 less'));
      expect(less, contains('A: −৳2'));
      expect(less, isNot(contains('Biggest')));
      expect(
        say([spent(12, 2, 'A', 100), spent(11, 2, 'A', 100)]),
        contains('the same as the time before'),
      );
      expect(
        say([spent(12, 2, 'A', 100)]),
        contains('no spending from the time before'),
      );
    });
  });
}
