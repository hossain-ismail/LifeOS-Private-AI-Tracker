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
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "Can I afford 3000?"
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );

  group('the question', () {
    void expectPrice(String q, double? price) {
      final query = parser.parse(q);
      expect(query?.tool, AskTool.canAfford, reason: q);
      expect(query?.amount, price, reason: q);
    }

    test('English, Bengali and Banglish, with the price', () {
      expectPrice('can I afford 3000 shoes?', 3000);
      expectPrice('can i buy a phone for 25000', 25000);
      expectPrice('আমি কি এখন ৩,০০০ টাকার জুতো কিনতে পারি?', 3000);
      expectPrice('ami ki 500 takar shirt kinte pari?', 500);
    });
    test('thousands and lakh words, and commas', () {
      expectPrice('can I afford 5k?', 5000);
      expectPrice('can I afford 2.5 thousand?', 2500);
      expectPrice('২ হাজার টাকার জিনিস কিনতে পারব?', 2000);
      expectPrice('can I afford 1 lakh?', 100000);
      expectPrice('can I afford 1,20,000?', 120000);
    });
    test('the biggest number is the price', () {
      expectPrice('can I afford 2 shirts for 3000?', 3000);
    });
    test('no price', () {
      expectPrice('can I afford it?', null);
    });
    test('"and 5000?" asks again with another price', () {
      const first = AskQuery(tool: AskTool.canAfford, amount: 3000);
      final q = parser.followUp('and 5000?', first)!;
      expect(q.tool, AskTool.canAfford);
      expect(q.amount, 5000);
      expect(parser.followUp('and last month?', first), isNull);
    });
  });

  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  var n = 0;
  Transaction spent(int day, int minor) => Transaction(
    id: 't${n++}',
    type: TransactionType.expense,
    accountId: 'a',
    categoryId: 'c',
    amountMinor: minor,
    direction: null,
    occurredAt: DateTime.utc(2026, 12, day, 6),
    note: null,
    transferGroupId: null,
    source: TransactionSource.manual,
    items: const [],
  );
  // 100.00 a day for 10 days: 1,000.00 spent, 2,100.00 still to come.
  final tenDays = [for (var d = 1; d <= 10; d++) spent(d, 10000)];

  AffordResult run(
    double? price, {
    int opening = 1000000,
    List<Transaction>? transactions,
    int? budget,
  }) => AskExecutor(
    AskData(
      transactions: transactions ?? tenDays,
      accounts: [
        Account(
          id: 'a',
          name: 'a',
          type: AccountType.cash,
          currency: Currencies.bdt,
          openingBalanceMinor: opening,
          archived: false,
          sortOrder: 0,
        ),
      ],
      categories: const [],
      timeEntries: const [],
      activities: const [],
      health: const [],
      clock: clock,
      weekStart: DateTime.saturday,
      currency: Currencies.bdt,
      budgets: [
        if (budget != null)
          Budget(
            id: 'b',
            categoryId: null,
            amountMinor: budget,
            period: BudgetPeriod.monthly,
            currencyCode: 'BDT',
            startDay: const CalendarDay(2026, 1, 1),
          ),
      ],
    ),
  ).run(AskQuery(tool: AskTool.canAfford, amount: price)) as AffordResult;

  test('the numbers: price in small units, balance, what is still to come', () {
    final r = run(3000);
    expect(r.priceMinor, 300000);
    expect(r.balanceMinor, 900000);
    expect(r.stillToSpendMinor, 210000);
    expect(r.budgetRoomMinor, isNull);
    // Budget 5,000 less the 3,100 this month will cost.
    expect(run(3000, budget: 500000).budgetRoomMinor, 190000);
  });

  group('the answer', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say(AffordResult r) => AskAnswerFormatter(
      language: AppLanguage.english,
      currency: Currencies.bdt,
      today: const CalendarDay(2026, 12, 10),
      dayOf: (d) => const CalendarDay(2026, 12, 10),
      categories: const [],
      activities: const [],
    ).format(r).toString();

    test('yes, with what would be left at month end', () {
      // 9,000 - 3,000 - 2,100.
      final text = say(run(3000));
      expect(text, startsWith('Yes. About ৳3,900 would be left'));
      expect(text, contains('In your accounts now: ৳9,000.'));
      expect(text, contains('until month end: about ৳2,100.'));
      expect(text, isNot(contains('budget')));
    });
    test('money now, but not by month end', () {
      final text = say(run(8000));
      expect(text, startsWith('You have the money, but'));
      expect(text, contains('1,100 short'));
    });
    test('not enough money', () {
      final text = say(run(9500));
      expect(text, startsWith('Not now: your accounts hold only ৳9,000.'));
      expect(text, isNot(contains('In your accounts now')));
    });
    test('the edges: exactly the balance, exactly nothing left', () {
      expect(say(run(9000)), startsWith('You have the money'));
      expect(say(run(6900)), startsWith('Yes. About ৳0'));
    });
    test('too few records: the balance only, and it says so', () {
      final text = say(run(3000, transactions: [spent(10, 10000)]));
      expect(text, startsWith('Yes, you have the money: ৳6,900'));
      expect(text, contains('usual daily spending yet'));
      expect(text, isNot(contains('until month end')));
    });
    test('the monthly budget', () {
      expect(say(run(3000, budget: 500000)), contains('1,100 over'));
      expect(
        say(run(1000, budget: 500000)),
        contains('fits your monthly budget'),
      );
      expect(say(run(1900, budget: 500000)), contains('fits'));
      // Exactly what is left of the budget is not "over".
      expect(say(run(1900, budget: 500000)), isNot(contains('over your')));
    });
    test('no price, or no money on record', () {
      expect(say(run(null)), startsWith('How much is it?'));
      expect(
        say(run(10, opening: 0, transactions: [])),
        startsWith('Add your account balances so I can tell'),
      );
    });
  });
}
