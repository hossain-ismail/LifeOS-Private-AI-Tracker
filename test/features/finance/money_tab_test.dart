import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/presentation/money_tab.dart';
import 'package:lifeos/features/finance/presentation/transaction_form_page.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  const phone = Size(411, 914);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<FakeTransactionRepository> openMoney(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    FakeTransactionRepository? transactions,
    FakeAccountRepository? accounts,
  }) async {
    final accountRepo = accounts ?? FakeAccountRepository.sample();
    final txRepo =
        transactions ?? FakeTransactionRepository.sample(accountRepo);
    await openScreen(
      tester,
      AppRoutes.shell,
      size: phone,
      phoneLocale: locale,
      accounts: accountRepo,
      transactions: txRepo,
    );
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(locale.languageCode == 'bn' ? 'অর্থ' : 'Money'),
      ),
    );
    await settle(tester);
    expect(find.byType(MoneyTab), findsOneWidget);
    return txRepo;
  }

  group('the top of the tab', () {
    testWidgets('the month, the total balance and the month\'s income and '
        'spending, with two decimals', (tester) async {
      await openMoney(tester);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Total balance'), findsOneWidget);
      // bKash 8,420.00 - 14,630.00 and DBBL 31,000.00 + 51,940.00, in BDT
      // only (dollars and the archived wallet are not in it).
      expect(find.text('৳76,730.00'), findsOneWidget);
      expect(find.textContaining('↑ Income ৳50,000.00'), findsOneWidget);
      expect(find.textContaining('↓ Spent ৳690.00'), findsOneWidget);
    });

    testWidgets('dollars are never added to taka', (tester) async {
      await openMoney(tester);
      // A \$12.00 coffee is in the data, but the taka numbers do not move.
      expect(find.textContaining('↓ Spent ৳690.00'), findsOneWidget);
      expect(find.text('৳76,730.00'), findsOneWidget);
    });

    testWidgets("an archived account's money is not in the total", (
      tester,
    ) async {
      final accounts = FakeAccountRepository([
        ...FakeAccountRepository.sample().items,
        Account(
          id: 'a9',
          name: 'Closed bank',
          type: AccountType.bank,
          currency: Currencies.bdt,
          openingBalanceMinor: 99900000,
          archived: true,
          sortOrder: 9,
        ),
      ]);
      await openMoney(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository.sample(accounts),
      );
      expect(find.text('৳76,730.00'), findsOneWidget);
    });

    testWidgets('a transfer is in no one\'s spending or income', (
      tester,
    ) async {
      await openMoney(tester);
      // The 2,000.00 transfer of yesterday is not in "Spent" or "Income".
      expect(find.textContaining('↓ Spent ৳690.00'), findsOneWidget);
      expect(find.textContaining('↑ Income ৳50,000.00'), findsOneWidget);
    });

    testWidgets('Bengali: words and digits', (tester) async {
      await openMoney(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('ডিসেম্বর ২০২৬'), findsOneWidget);
      expect(find.text('মোট জমা'), findsOneWidget);
      expect(find.text('৳৭৬,৭৩০.০০'), findsOneWidget);
    });
  });

  group('the list', () {
    testWidgets('is grouped by day and each line reads well', (tester) async {
      await openMoney(tester);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);

      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Food · bKash'), findsNWidgets(2)); // lunch and snack
      expect(find.text('−৳250.00'), findsOneWidget);
      expect(find.text('Bus fare'), findsOneWidget);
      expect(find.text('−৳60.00'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('+৳50,000.00'), findsOneWidget);
    });

    testWidgets('a purchase after midnight in the user\'s zone is under Today, '
        'though UTC says yesterday', (tester) async {
      await openMoney(tester);
      final today = tester.getRect(find.text('Today'));
      final yesterday = tester.getRect(find.text('Yesterday'));
      final snack = tester.getRect(find.text('Late snack'));
      expect(snack.top, greaterThan(today.top));
      expect(snack.top, lessThan(yesterday.top), reason: 'above Yesterday');
    });

    testWidgets('a note that repeats its category does not repeat it again', (
      tester,
    ) async {
      await openMoney(tester);
      // The salary line has the note "Salary" in category Salary: its second
      // line is just the account.
      expect(find.text('DBBL'), findsOneWidget);
      expect(find.text('Salary · DBBL'), findsNothing);
    });

    testWidgets(
      "a purchase after midnight in the user's zone is under Today, though "
      'UTC says yesterday',
      (tester) async {
        await openMoney(tester);
        final today = tester.getRect(find.text('Today'));
        final yesterday = tester.getRect(find.text('Yesterday'));
        final snack = tester.getRect(find.text('Late snack'));
        expect(snack.top, greaterThan(today.top));
        expect(snack.top, lessThan(yesterday.top), reason: 'above Yesterday');
      },
    );

    testWidgets('a note that repeats its category does not repeat it again', (
      tester,
    ) async {
      await openMoney(tester);
      // The salary line has the note "Salary" in category Salary: its second
      // line is just the account.
      expect(find.text('DBBL'), findsOneWidget);
      expect(find.text('Salary · DBBL'), findsNothing);
    });

    testWidgets('shows the products of an expense', (tester) async {
      await openMoney(tester);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('2 hali Eggs, 1 kg Onion'), findsOneWidget);
      expect(find.text('−৳180.00'), findsOneWidget);
    });

    testWidgets('a transfer is one line, "from → to", and says it is not an '
        'expense', (tester) async {
      await openMoney(tester);
      expect(find.text('bKash → DBBL'), findsOneWidget);
      expect(find.text('Transfer · not an expense'), findsOneWidget);
      expect(find.text('৳2,000.00'), findsOneWidget);
    });

    testWidgets('an empty month says so', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openMoney(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts),
      );
      expect(find.textContaining('No transactions this month'), findsOneWidget);
    });

    testWidgets('a new transaction appears at once', (tester) async {
      final txs = await openMoney(tester);
      await txs.addSimple(
        TransactionDraft(
          type: TransactionType.expense,
          accountId: 'a1',
          categoryId: 'c-food',
          amountMinor: 9900,
          occurredAt: DateTime.utc(2026, 12, 13, 11),
          note: 'Tea',
        ),
      );
      await settle(tester);
      expect(find.text('Tea'), findsOneWidget);
      expect(find.text('−৳99.00'), findsOneWidget);
    });
  });

  group('filters', () {
    testWidgets('Expenses, Income and Transfers show only their kind', (
      tester,
    ) async {
      await openMoney(tester);
      await tester.tap(find.text('Expenses'));
      await settle(tester);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Salary'), findsNothing);
      expect(find.text('bKash → DBBL'), findsNothing);

      await tester.tap(find.text('Income').last);
      await settle(tester);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);

      await tester.tap(find.text('Transfers'));
      await settle(tester);
      expect(find.text('bKash → DBBL'), findsOneWidget);
      expect(find.text('Salary'), findsNothing);

      await tester.tap(find.text('All'));
      await settle(tester);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
    });
  });

  group('months', () {
    testWidgets('the previous month shows its own lines and numbers', (
      tester,
    ) async {
      await openMoney(tester);
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await settle(tester);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
      expect(find.textContaining('↓ Spent ৳12,000.00'), findsOneWidget);
      expect(find.textContaining('↑ Income ৳0.00'), findsOneWidget);
    });

    testWidgets('you cannot go past the current month', (tester) async {
      await openMoney(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await settle(tester);
      expect(find.text('December 2026'), findsOneWidget);
    });

    testWidgets('previous then next comes back', (tester) async {
      await openMoney(tester);
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await settle(tester);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
    });
  });

  group('search position', () {
    testWidgets('the search box opens right under the header, above the '
        'balance', (tester) async {
      await openMoney(tester);
      await tester.tap(find.bySemanticsLabel('Search'));
      await settle(tester);
      final box = tester.getRect(find.byType(TextField));
      final balance = tester.getRect(find.text('Total balance'));
      expect(box.top, lessThan(balance.top));
    });
  });

  group('search', () {
    Future<void> search(WidgetTester tester, String text) async {
      await tester.tap(find.bySemanticsLabel('Search'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), text);
      await settle(tester);
    }

    testWidgets('looks through every month, not only this one', (tester) async {
      await openMoney(tester);
      await search(tester, 'rent');
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
    });

    testWidgets('finds by product name, account and category', (tester) async {
      await openMoney(tester);
      await search(tester, 'onion');
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);

      await tester.enterText(find.byType(TextField), 'dbbl');
      await settle(tester);
      expect(find.text('Bus fare'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('bKash → DBBL'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'transport');
      await settle(tester);
      expect(find.text('Bus fare'), findsOneWidget);
    });

    testWidgets('capital letters do not matter', (tester) async {
      await openMoney(tester);
      await search(tester, 'LUNCH');
      expect(find.text('Lunch'), findsOneWidget);
    });

    testWidgets('no match says so', (tester) async {
      await openMoney(tester);
      await search(tester, 'zzz');
      expect(find.text('Nothing matches your search.'), findsOneWidget);
    });

    testWidgets('closing the search brings the month back', (tester) async {
      await openMoney(tester);
      await search(tester, 'rent');
      await tester.tap(find.bySemanticsLabel('Close search'));
      await settle(tester);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Rent'), findsNothing);
    });

    testWidgets('works together with the kind filter', (tester) async {
      await openMoney(tester);
      await tester.tap(find.text('Income').last);
      await settle(tester);
      await search(tester, 'bkash');
      expect(find.text('Salary'), findsNothing);
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('Nothing matches your search.'), findsOneWidget);
    });
  });

  group('getting to the form', () {
    testWidgets('the + button opens a new expense', (tester) async {
      await openMoney(tester);
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await settle(tester);
      expect(find.byType(TransactionFormPage), findsOneWidget);
      expect(find.text('Add expense'), findsOneWidget);
    });

    testWidgets('on the Income filter, + opens a new income', (tester) async {
      await openMoney(tester);
      await tester.tap(find.text('Income').last);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await settle(tester);
      expect(find.text('Add income'), findsOneWidget);
    });

    testWidgets('tapping a line opens it to change', (tester) async {
      await openMoney(tester);
      await tester.ensureVisible(find.text('Lunch'));
      await tester.pump();
      await tester.tap(find.text('Lunch'));
      await settle(tester);
      expect(find.text('Edit expense'), findsOneWidget);
    });

    testWidgets('tapping a transfer opens the transfer', (tester) async {
      await openMoney(tester);
      await tester.ensureVisible(find.text('bKash → DBBL'));
      await tester.pump();
      await tester.tap(find.text('bKash → DBBL'));
      await settle(tester);
      expect(find.text('Edit transfer'), findsOneWidget);
    });
  });
}
