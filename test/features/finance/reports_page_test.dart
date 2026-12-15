import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/presentation/charts/bar_chart.dart';
import 'package:lifeos/features/finance/presentation/charts/donut_chart.dart';
import 'package:lifeos/features/finance/presentation/reports_page.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  const phone = Size(411, 914);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openReports(
    WidgetTester tester, {
    FakeTransactionRepository? transactions,
    FakeAccountRepository? accounts,
    Locale locale = const Locale('en', 'US'),
    bool viaMoney = false,
  }) async {
    final accountRepo = accounts ?? FakeAccountRepository.sample();
    await openScreen(
      tester,
      viaMoney ? AppRoutes.shell : AppRoutes.reports,
      size: phone,
      phoneLocale: locale,
      accounts: accountRepo,
      transactions:
          transactions ?? FakeTransactionRepository.sample(accountRepo),
    );
    await settle(tester);
    if (viaMoney) {
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('Money'),
        ),
      );
      await settle(tester);
      await tester.ensureVisible(find.text('See where your money goes'));
      await tester.pump();
      await tester.tap(find.text('See where your money goes'));
      await settle(tester);
    }
    expect(find.byType(ReportsPage), findsOneWidget);
  }

  Future<void> goBackMonths(WidgetTester tester, int n) async {
    for (var i = 0; i < n; i++) {
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await settle(tester);
    }
  }

  group('spending', () {
    testWidgets('the total, and each category with its share and amount', (
      tester,
    ) async {
      await openReports(tester);
      expect(find.text('December 2026'), findsOneWidget);
      expect(
        find.text('৳690.00'),
        findsOneWidget,
        reason: 'the middle of the donut',
      );
      expect(find.text('total spent'), findsOneWidget);
      // 450 / 180 / 60 of 690: 65.2%, 26.1%, 8.7% -> 65 + 26 + 9 = 100.
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('৳450.00'), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('26%'), findsOneWidget);
      expect(find.text('৳180.00'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text('9%'), findsOneWidget);
      expect(find.text('৳60.00'), findsOneWidget);
    });

    testWidgets('dollars are not in the taka report', (tester) async {
      await openReports(tester);
      expect(find.textContaining(r'$'), findsNothing);
      expect(find.text('৳690.00'), findsOneWidget);
    });

    testWidgets('there are two charts: the donut and the six months', (
      tester,
    ) async {
      await openReports(tester);
      expect(find.byType(DonutChart), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(BarChart),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byType(BarChart), findsOneWidget);
    });

    testWidgets('the change from last month, in whole percent', (tester) async {
      await openReports(tester);
      await tester.scrollUntilVisible(
        find.text('Monthly spending'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      // 690.00 against 12,000.00 in November: 94% less.
      expect(find.text('↓ 94% vs November'), findsOneWidget);
    });

    testWidgets('categories beyond the fifth are gathered as Other', (
      tester,
    ) async {
      final accounts = FakeAccountRepository.sample();
      Transaction t(String id, String cat, int amount) => Transaction(
        id: id,
        type: TransactionType.expense,
        accountId: 'a1',
        categoryId: cat,
        amountMinor: amount,
        direction: null,
        occurredAt: DateTime.utc(2026, 12, 13, 8),
        note: null,
        transferGroupId: null,
        source: TransactionSource.manual,
        items: const [],
      );
      await openReports(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts, [
          t('1', 'c-food', 70000),
          t('2', 'c-groceries', 60000),
          t('3', 'c-transport', 50000),
          t('4', 'c-bills', 40000),
          t('5', 'c-shopping', 35000),
          t('6', 'c-health', 20000),
          t('7', 'c-education', 10000),
        ]),
      );
      expect(find.text('Other'), findsOneWidget);
      expect(
        find.text('৳300.00'),
        findsOneWidget,
        reason: '200 + 100 gathered... ',
      );
    });
  });

  group('income and savings', () {
    testWidgets('income by category', (tester) async {
      await openReports(tester);
      await tester.tap(find.text('Income').last);
      await settle(tester);
      expect(find.text('total income'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('৳50,000.00'), findsWidgets);
    });

    testWidgets('savings: what was kept, and how much of the income', (
      tester,
    ) async {
      await openReports(tester);
      await tester.tap(find.text('Savings'));
      await settle(tester);
      expect(find.text('৳49,310.00'), findsOneWidget);
      expect(find.text('৳50,000.00'), findsOneWidget);
      expect(find.text('৳690.00'), findsOneWidget);
      expect(find.text('You kept 98% of your income'), findsOneWidget);
    });

    testWidgets('a month with more spent than earned is said plainly', (
      tester,
    ) async {
      await openReports(tester);
      await tester.tap(find.text('Savings'));
      await settle(tester);
      await goBackMonths(
        tester,
        1,
      ); // November: 12,000.00 spent, nothing earned
      expect(find.text('−৳12,000.00'), findsOneWidget);
      expect(
        find.textContaining('You kept'),
        findsNothing,
        reason: 'no income, no rate',
      );
    });
  });

  group('months', () {
    testWidgets('the previous month has its own numbers', (tester) async {
      await openReports(tester);
      await goBackMonths(tester, 1);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('৳12,000.00'), findsWidgets);
    });

    testWidgets('a month with nothing says so', (tester) async {
      await openReports(tester);
      await goBackMonths(tester, 2);
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('No data for this month.'), findsOneWidget);
    });

    testWidgets('no comparison when last month had nothing', (tester) async {
      await openReports(tester);
      await goBackMonths(tester, 1); // November, October was empty
      await tester.scrollUntilVisible(
        find.text('Monthly spending'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.textContaining('vs October'), findsNothing);
    });

    testWidgets('you cannot go past the current month', (tester) async {
      await openReports(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await settle(tester);
      expect(find.text('December 2026'), findsOneWidget);
    });
  });

  group('for people who cannot see the chart', () {
    testWidgets('the donut describes itself in words', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await openReports(tester);
        expect(
          find.bySemanticsLabel('Spending: total ৳690.00. Biggest: Food, 65%.'),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('the bars list every month in words', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await openReports(tester);
        await tester.scrollUntilVisible(
          find.byType(BarChart),
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(
          find.bySemanticsLabel(
            RegExp(
              r'Monthly spending, last six months: July ৳0\.00, .*'
              r'November ৳12,000\.00, December ৳690\.00',
            ),
          ),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });
  });

  group('each tab has its own bars and its own change', () {
    /// November: 40,000 in, 20,000 out. December: 50,000 in, 10,000 out.
    FakeTransactionRepository twoMonths(FakeAccountRepository accounts) {
      Transaction t(
        String id,
        TransactionType type,
        String cat,
        int amount,
        DateTime at,
      ) => Transaction(
        id: id,
        type: type,
        accountId: 'a1',
        categoryId: cat,
        amountMinor: amount,
        direction: null,
        occurredAt: at,
        note: null,
        transferGroupId: null,
        source: TransactionSource.manual,
        items: const [],
      );
      return FakeTransactionRepository(accounts, [
        t(
          'i1',
          TransactionType.income,
          'c-salary',
          4000000,
          DateTime.utc(2026, 11, 5, 8),
        ),
        t(
          'e1',
          TransactionType.expense,
          'c-rent',
          2000000,
          DateTime.utc(2026, 11, 6, 8),
        ),
        t(
          'i2',
          TransactionType.income,
          'c-salary',
          5000000,
          DateTime.utc(2026, 12, 5, 8),
        ),
        t(
          'e2',
          TransactionType.expense,
          'c-food',
          1000000,
          DateTime.utc(2026, 12, 6, 8),
        ),
      ]);
    }

    Future<void> scrollToMonths(WidgetTester tester, String title) =>
        tester.scrollUntilVisible(
          find.text(title),
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        );

    testWidgets('spending: down 50% from November', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openReports(
        tester,
        accounts: accounts,
        transactions: twoMonths(accounts),
      );
      await scrollToMonths(tester, 'Monthly spending');
      expect(find.text('↓ 50% vs November'), findsOneWidget);
    });

    testWidgets('income: up 25% from November', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openReports(
        tester,
        accounts: accounts,
        transactions: twoMonths(accounts),
      );
      await tester.tap(find.text('Income').last);
      await settle(tester);
      await scrollToMonths(tester, 'Monthly income');
      expect(find.text('↑ 25% vs November'), findsOneWidget);
    });

    testWidgets('savings has no change line, and its bars show what was kept', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        final accounts = FakeAccountRepository.sample();
        await openReports(
          tester,
          accounts: accounts,
          transactions: twoMonths(accounts),
        );
        await tester.tap(find.text('Savings'));
        await settle(tester);
        await scrollToMonths(tester, 'Monthly savings');
        expect(find.textContaining(' vs '), findsNothing);
        // November kept 20,000.00, December kept 40,000.00.
        expect(
          find.bySemanticsLabel(
            RegExp(
              r'Monthly savings, last six months: .*November ৳20,000\.00, December ৳40,000\.00',
            ),
          ),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('dollars never stand in for taka in the bars, whichever comes '
        'first', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final accounts = FakeAccountRepository.sample();
        Transaction t(
          String id,
          TransactionType type,
          String account,
          String cat,
          int amount,
        ) => Transaction(
          id: id,
          type: type,
          accountId: account,
          categoryId: cat,
          amountMinor: amount,
          direction: null,
          occurredAt: DateTime.utc(2026, 12, 6, 8),
          note: null,
          transferGroupId: null,
          source: TransactionSource.manual,
          items: const [],
        );
        // A dollar income and a taka expense: the dollars come first in the
        // month's totals, but the report is in taka.
        await openReports(
          tester,
          accounts: accounts,
          transactions: FakeTransactionRepository(accounts, [
            t('d1', TransactionType.income, 'a3', 'c-salary', 777700),
            t('b1', TransactionType.expense, 'a1', 'c-food', 100000),
          ]),
        );
        await tester.tap(find.text('Income').last);
        await settle(tester);
        await scrollToMonths(tester, 'Monthly income');
        expect(
          find.bySemanticsLabel(RegExp(r'Monthly income, .*December ৳0\.00')),
          findsOneWidget,
          reason: 'no taka income this month, whatever the dollars did',
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('income bars show income, not spending', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final accounts = FakeAccountRepository.sample();
        await openReports(
          tester,
          accounts: accounts,
          transactions: twoMonths(accounts),
        );
        await tester.tap(find.text('Income').last);
        await settle(tester);
        await scrollToMonths(tester, 'Monthly income');
        expect(
          find.bySemanticsLabel(
            RegExp(
              r'Monthly income, last six months: .*November ৳40,000\.00, December ৳50,000\.00',
            ),
          ),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });
  });

  group('getting there and Bengali', () {
    testWidgets('the Money tab has a Reports card', (tester) async {
      await openReports(tester, viaMoney: true);
      expect(find.text('Reports'), findsOneWidget);
    });

    testWidgets('Bengali words and digits', (tester) async {
      await openReports(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('ডিসেম্বর ২০২৬'), findsOneWidget);
      expect(find.text('৳৬৯০.০০'), findsOneWidget);
      expect(find.text('৬৫%'), findsOneWidget);
      expect(find.text('খাবার'), findsOneWidget);
      expect(find.text('মোট খরচ'), findsOneWidget);
    });
  });
}
