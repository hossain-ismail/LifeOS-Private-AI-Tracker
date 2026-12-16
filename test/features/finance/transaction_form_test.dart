import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/item_unit.dart';
import 'package:lifeos/shared/time/user_clock.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/presentation/money_tab.dart';
import 'package:lifeos/features/finance/presentation/transaction_form_page.dart';
import 'package:lifeos/shared/widgets/soft_card.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  const phone = Size(411, 914);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeAccountRepository accounts;
  late FakeTransactionRepository txs;

  Future<void> openForm(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    Size size = phone,
    bool empty = false,
    FakeBudgetRepository? budgets,
  }) async {
    accounts = FakeAccountRepository.sample();
    txs = empty
        ? FakeTransactionRepository(accounts)
        : FakeTransactionRepository.sample(accounts);
    await openScreen(
      tester,
      AppRoutes.shell,
      size: size,
      phoneLocale: locale,
      accounts: accounts,
      transactions: txs,
      budgets: budgets,
    );
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text('Money'),
      ),
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await settle(tester);
    expect(find.byType(TransactionFormPage), findsOneWidget);
  }

  Future<void> openLine(WidgetTester tester, String text) async {
    accounts = FakeAccountRepository.sample();
    txs = FakeTransactionRepository.sample(accounts);
    await openScreen(
      tester,
      AppRoutes.shell,
      size: phone,
      accounts: accounts,
      transactions: txs,
    );
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text('Money'),
      ),
    );
    await settle(tester);
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await settle(tester);
    expect(find.byType(TransactionFormPage), findsOneWidget);
  }

  Finder amountBox() => find.byType(TextField).first;

  /// The n-th text box inside the open bottom sheet (not the page behind).
  Finder sheetField(int n) => find
      .descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      )
      .at(n);

  Future<void> tapSave(WidgetTester tester) async {
    // A long form builds its lower part only when scrolled to.
    await tester.scrollUntilVisible(
      find.text('Save'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);
  }

  group('adding an expense', () {
    testWidgets('amount, category and account are saved with today\'s date', (
      tester,
    ) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '250');
      await tester.ensureVisible(find.text('Groceries'));
      await tester.tap(find.text('Groceries'));
      await tester.enterText(find.byType(TextField).last, 'Weekly shopping');
      await tapSave(tester);

      final saved = txs.items.last;
      expect(saved.type, TransactionType.expense);
      expect(saved.amountMinor, 25000);
      expect(saved.categoryId, 'c-groceries');
      expect(saved.accountId, 'a1');
      expect(saved.note, 'Weekly shopping');
      expect(saved.occurredAt, testNow);
      expect(find.byType(MoneyTab), findsOneWidget);
      expect(find.text('Weekly shopping'), findsOneWidget);
    });

    testWidgets('decimals, commas and Bengali digits are understood', (
      tester,
    ) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '১,২৩৪.৫০');
      await tapSave(tester);
      expect(txs.items.last.amountMinor, 123450);
    });

    testWidgets('a quick amount fills the box', (tester) async {
      await openForm(tester);
      await tester.tap(find.text('500'));
      await tester.pump();
      expect(tester.widget<TextField>(amountBox()).controller!.text, '500');
      await tapSave(tester);
      expect(txs.items.last.amountMinor, 50000);
    });

    testWidgets('a long category name stays on one line, never broken in the '
        'middle of the word', (tester) async {
      await openForm(tester);
      final size = tester.getSize(find.text('Entertainment'));
      // One line of 11 high text, not two.
      expect(size.height, lessThan(11 * 1.6));
    });

    testWidgets('the first account and category are chosen already', (
      tester,
    ) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '10');
      await tapSave(tester);
      expect(txs.items.last.accountId, 'a1');
      expect(txs.items.last.categoryId, 'c-food');
    });

    testWidgets('another account can be picked', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '10');
      await tester.ensureVisible(find.text('bKash').first);
      await tester.tap(find.text('bKash').first);
      await settle(tester);
      await tester.tap(find.text('DBBL').last);
      await settle(tester);
      await tapSave(tester);
      expect(txs.items.last.accountId, 'a2');
    });

    testWidgets('archived accounts are not offered', (tester) async {
      await openForm(tester);
      await tester.ensureVisible(find.text('bKash').first);
      await tester.tap(find.text('bKash').first);
      await settle(tester);
      expect(find.text('Old wallet'), findsNothing);
      expect(find.text('DBBL'), findsOneWidget);
    });

    testWidgets('another day can be picked', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '10');
      await tester.ensureVisible(find.text('Today, 13 December'));
      await tester.tap(find.text('Today, 13 December'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('10'),
        ),
      );
      await tester.tap(find.text('OK'));
      await settle(tester);
      expect(find.text('10 December'), findsOneWidget);
      await tapSave(tester);
      // Noon on 10 December in Dhaka.
      expect(txs.items.last.occurredAt, DateTime.utc(2026, 12, 10, 6));
    });
  });

  group('what is refused', () {
    testWidgets('an empty amount', (tester) async {
      await openForm(tester);
      await tapSave(tester);
      expect(find.text('Enter an amount like 250 or 250.50.'), findsOneWidget);
      expect(find.byType(TransactionFormPage), findsOneWidget);
    });

    testWidgets('zero', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '0');
      await tapSave(tester);
      expect(find.text('Enter an amount above zero.'), findsOneWidget);
    });

    testWidgets('three decimals and a huge number', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '1.234');
      await tapSave(tester);
      expect(
        find.text('Use at most two digits after the point.'),
        findsOneWidget,
      );
      await tester.enterText(amountBox(), '99999999999');
      await tapSave(tester);
      expect(find.text('That amount is too large.'), findsOneWidget);
    });

    testWidgets('an over-long note', (tester) async {
      await openForm(tester);
      final before = txs.items.length;
      await tester.enterText(amountBox(), '10');
      await tester.enterText(find.byType(TextField).last, 'n' * 201);
      await tapSave(tester);
      expect(
        find.text('Use at most 200 characters in the note.'),
        findsOneWidget,
      );
      expect(txs.items.length, before, reason: 'nothing was added');
    });

    testWidgets('the message goes away when the amount is typed again', (
      tester,
    ) async {
      await openForm(tester);
      await tapSave(tester);
      await tester.enterText(amountBox(), '5');
      await tester.pump();
      expect(find.text('Enter an amount like 250 or 250.50.'), findsNothing);
    });
  });

  group('the three kinds', () {
    testWidgets('income shows income categories and no items', (tester) async {
      await openForm(tester);
      expect(find.text('Items'), findsOneWidget);
      await tester.tap(find.text('Income').last);
      await settle(tester);
      expect(find.text('Add income'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      expect(find.text('Items'), findsNothing);

      await tester.enterText(amountBox(), '5000');
      await tapSave(tester);
      expect(txs.items.last.type, TransactionType.income);
      expect(txs.items.last.categoryId, 'c-salary');
    });

    testWidgets('a transfer has from, to and date but no category', (
      tester,
    ) async {
      await openForm(tester);
      await tester.tap(find.text('Transfer').last);
      await settle(tester);
      expect(find.text('Add transfer'), findsOneWidget);
      expect(find.text('From'), findsOneWidget);
      expect(find.text('To'), findsOneWidget);
      expect(find.text('Category'), findsNothing);
      expect(find.text('Items'), findsNothing);

      await tester.enterText(amountBox(), '1000');
      await tapSave(tester);
      final rows = txs.items.where((t) => t.isTransfer).toList();
      expect(rows.length, 4, reason: 'two old rows and two new ones');
      final newOut = rows.lastWhere(
        (r) => r.direction == TransferDirection.outgoing,
      );
      final newIn = rows.lastWhere(
        (r) => r.direction == TransferDirection.incoming,
      );
      expect(newOut.accountId, 'a1');
      expect(newIn.accountId, 'a2', reason: 'the first other taka account');
      expect(newOut.amountMinor, 100000);
      expect(newOut.transferGroupId, newIn.transferGroupId);
    });

    testWidgets('"To" offers only other accounts in the same currency', (
      tester,
    ) async {
      await openForm(tester);
      await tester.tap(find.text('Transfer').last);
      await settle(tester);
      await tester.ensureVisible(find.text('To'));
      await tester.tap(find.textContaining('DBBL').first);
      await settle(tester);
      expect(find.text('PayPal'), findsNothing, reason: 'a dollar account');
      expect(find.text('Old wallet'), findsNothing, reason: 'archived');
      // bKash is the sender, so it is not offered either.
      expect(find.text('bKash'), findsOneWidget);
    });

    testWidgets('the kind switch is not shown when changing a transfer', (
      tester,
    ) async {
      await openLine(tester, 'bKash → DBBL');
      expect(find.text('Expense'), findsNothing);
      expect(find.text('Edit transfer'), findsOneWidget);
    });
  });

  group('products inside an expense', () {
    Future<void> addEggs(WidgetTester tester, {String price = '100'}) async {
      await tester.ensureVisible(find.text('+ Add'));
      await tester.tap(find.text('+ Add'));
      await settle(tester);
      await tester.enterText(sheetField(0), 'Eggs');
      await tester.enterText(sheetField(1), '2');
      await tester.tap(find.text('pcs'));
      await settle(tester);
      await tester.tap(find.text('hali').last);
      await settle(tester);
      await tester.enterText(sheetField(2), price);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Save'),
        ),
      );
      await settle(tester);
    }

    testWidgets('are added from a sheet and shown with their price per '
        'piece', (tester) async {
      await openForm(tester);
      await addEggs(tester);
      expect(find.text('Eggs'), findsOneWidget);
      expect(find.text('2 hali · ৳12.50 / pcs'), findsOneWidget);
      // The product's price (the quick button "100" is a different widget).
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('Eggs'),
            matching: find.byType(RowTile),
          ),
          matching: find.text('৳100'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('are saved with the expense', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '100');
      await addEggs(tester);
      await tapSave(tester);
      final saved = txs.items.last;
      expect(saved.items.single.name, 'Eggs');
      expect(saved.items.single.quantityMilli, 2000);
      expect(saved.items.single.unit, ItemUnit.hali);
      expect(saved.items.single.amountMinor, 10000);
      expect(saved.items.single.quantityBaseMilli, 8000);
    });

    testWidgets('a warning appears when prices do not add up, and saving '
        'still works', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '200');
      await addEggs(tester);
      expect(
        find.text('The items add up to ৳100, but the total is ৳200.'),
        findsOneWidget,
      );
      await tapSave(tester);
      expect(txs.items.last.amountMinor, 20000);
    });

    testWidgets('no warning when they add up', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '100');
      await addEggs(tester);
      expect(find.textContaining('The items add up'), findsNothing);
    });

    testWidgets('a product needs a name', (tester) async {
      await openForm(tester);
      await tester.ensureVisible(find.text('+ Add'));
      await tester.tap(find.text('+ Add'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Save'),
        ),
      );
      await settle(tester);
      expect(find.text('Please enter a name.'), findsOneWidget);
    });

    testWidgets('a product can be changed and removed', (tester) async {
      await openForm(tester);
      await addEggs(tester);
      await tester.tap(find.text('Eggs'));
      await settle(tester);
      await tester.enterText(sheetField(0), 'Duck eggs');
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Save'),
        ),
      );
      await settle(tester);
      expect(find.text('Duck eggs'), findsOneWidget);

      await tester.tap(find.text('Duck eggs'));
      await settle(tester);
      await tester.tap(find.text('Remove item'));
      await settle(tester);
      expect(find.text('Duck eggs'), findsNothing);
    });

    testWidgets('switching to income and back clears the products', (
      tester,
    ) async {
      await openForm(tester);
      await addEggs(tester);
      expect(find.text('Eggs'), findsOneWidget);
      await tester.tap(find.text('Income').last);
      await settle(tester);
      await tester.tap(find.text('Expense').last);
      await settle(tester);
      expect(find.text('Eggs'), findsNothing);
    });

    testWidgets('a product with only a name is fine', (tester) async {
      await openForm(tester);
      await tester.enterText(amountBox(), '100');
      await tester.ensureVisible(find.text('+ Add'));
      await tester.tap(find.text('+ Add'));
      await settle(tester);
      await tester.enterText(sheetField(0), 'Salt');
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Save'),
        ),
      );
      await settle(tester);
      await tapSave(tester);
      expect(txs.items.last.items.single.name, 'Salt');
      expect(txs.items.last.items.single.quantityMilli, isNull);
    });
  });

  group('changing a transaction', () {
    testWidgets('the form starts with what is saved', (tester) async {
      await openLine(tester, 'Lunch');
      expect(tester.widget<TextField>(amountBox()).controller!.text, '250');
      final note = tester.widget<TextField>(find.byType(TextField).last);
      expect(note.controller!.text, 'Lunch');
      expect(find.text('Today, 13 December'), findsOneWidget);
    });

    testWidgets('a new amount is saved and the time of day is kept', (
      tester,
    ) async {
      await openLine(tester, 'Lunch');
      final before = txs.items.firstWhere((t) => t.id == 't1').occurredAt;
      await tester.enterText(amountBox(), '300');
      await tapSave(tester);
      final after = txs.items.firstWhere((t) => t.id == 't1');
      expect(after.amountMinor, 30000);
      expect(after.occurredAt, before);
      expect(find.text('−৳300'), findsOneWidget);
    });

    testWidgets('changing only the note keeps the time of day', (tester) async {
      await openLine(tester, 'Bus fare');
      final before = txs.items.firstWhere((t) => t.id == 't2').occurredAt;
      expect(before, isNot(testNow), reason: 'not the current moment');
      await tester.enterText(find.byType(TextField).last, 'Bus fare to work');
      await tapSave(tester);
      expect(txs.items.firstWhere((t) => t.id == 't2').occurredAt, before);
    });

    testWidgets('moving to another day sets noon on that day', (tester) async {
      await openLine(tester, 'Bus fare');
      await tester.scrollUntilVisible(
        find.text('Today, 13 December'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Today, 13 December'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('11'),
        ),
      );
      await tester.tap(find.text('OK'));
      await settle(tester);
      await tapSave(tester);
      expect(
        txs.items.firstWhere((t) => t.id == 't2').occurredAt,
        DateTime.utc(2026, 12, 11, 6),
      );
    });

    testWidgets('an expense can become an income', (tester) async {
      await openLine(tester, 'Lunch');
      await tester.tap(find.text('Income').last);
      await settle(tester);
      await tapSave(tester);
      expect(
        txs.items.firstWhere((t) => t.id == 't1').type,
        TransactionType.income,
      );
    });

    testWidgets('a transfer\'s amount changes on both rows', (tester) async {
      await openLine(tester, 'bKash → DBBL');
      expect(tester.widget<TextField>(amountBox()).controller!.text, '2000');
      await tester.enterText(amountBox(), '500');
      await tapSave(tester);
      final rows = txs.items.where((t) => t.transferGroupId == 'g1').toList();
      expect(rows.map((r) => r.amountMinor), [50000, 50000]);
    });

    testWidgets('products of the expense are shown and can be changed', (
      tester,
    ) async {
      await openLine(tester, 'Groceries');
      expect(find.text('Eggs'), findsOneWidget);
      expect(find.text('Onion'), findsOneWidget);
      expect(find.text('2 hali · ৳12.50 / pcs'), findsOneWidget);
    });
  });

  group('deleting', () {
    testWidgets('asks first; Cancel keeps it', (tester) async {
      await openLine(tester, 'Lunch');
      await tester.tap(find.bySemanticsLabel('Delete'));
      await settle(tester);
      expect(find.text('Delete this transaction?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(txs.items.any((t) => t.id == 't1'), isTrue);
      expect(find.byType(TransactionFormPage), findsOneWidget);
    });

    testWidgets('confirming removes it and returns to the list', (
      tester,
    ) async {
      await openLine(tester, 'Lunch');
      await tester.tap(find.bySemanticsLabel('Delete'));
      await settle(tester);
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(txs.items.any((t) => t.id == 't1'), isFalse);
      expect(find.byType(MoneyTab), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
    });

    testWidgets('a transfer is removed on both sides and says so', (
      tester,
    ) async {
      await openLine(tester, 'bKash → DBBL');
      await tester.tap(find.bySemanticsLabel('Delete'));
      await settle(tester);
      expect(find.textContaining('Both sides of the transfer'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(txs.items.where((t) => t.isTransfer), isEmpty);
      expect(find.text('bKash → DBBL'), findsNothing);
    });

    testWidgets('a new transaction has no delete button', (tester) async {
      await openForm(tester);
      expect(find.bySemanticsLabel('Delete'), findsNothing);
    });
  });

  group('budget alerts after saving an expense', () {
    FakeBudgetRepository foodBudget(int limit) => FakeBudgetRepository([
      Budget(
        id: 'bf',
        categoryId: 'c-food',
        amountMinor: limit,
        period: BudgetPeriod.monthly,
        currencyCode: 'BDT',
        startDay: const CalendarDay(2026, 12, 1),
      ),
    ]);

    /// Any of the two sentences a budget alert uses.
    final budgetMessage = find.byWidgetPredicate(
      (w) =>
          w is Text &&
          (w.data?.contains('of the budget is used') == true ||
              w.data?.contains('budget reached') == true),
    );

    /// Saves a food expense of [amount] and waits for the message to appear.
    Future<void> saveFood(WidgetTester tester, String amount) async {
      await tester.enterText(amountBox(), amount);
      await tapSave(tester);
      await tester.pump(const Duration(milliseconds: 600));
    }

    Future<void> afterwards(WidgetTester tester) async {
      // Let the message show for its five seconds and slide away, frame by
      // frame (its animation needs frames, not one big jump of time).
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    testWidgets('crossing 80% says how much is used', (tester) async {
      // The sample has 450.00 of food this month: 75% of 600.00.
      await openForm(tester, budgets: foodBudget(60000));
      await saveFood(tester, '40'); // 490.00 of 600.00 is 81%
      expect(find.text('Food: 81% of the budget is used'), findsOneWidget);
      await afterwards(tester);
    });

    testWidgets('crossing 100% says the budget is reached, with the sums', (
      tester,
    ) async {
      await openForm(tester, budgets: foodBudget(50000));
      await saveFood(tester, '60'); // 510.00 of 500.00
      expect(find.text('Food: budget reached (৳510 of ৳500)'), findsOneWidget);
      await afterwards(tester);
    });

    testWidgets('staying in the same level says nothing again', (tester) async {
      await openForm(tester, budgets: foodBudget(55000)); // already 81%
      await saveFood(tester, '10');
      expect(budgetMessage, findsNothing);
      await afterwards(tester);
    });

    testWidgets('an expense that stays under 80% says nothing', (tester) async {
      await openForm(tester, budgets: foodBudget(600000));
      await saveFood(tester, '10');
      expect(budgetMessage, findsNothing);
      await afterwards(tester);
    });

    testWidgets('an income says nothing, even where an expense would', (
      tester,
    ) async {
      // A budget on all spending of 800.00: the month's 690.00 is 86%. If a
      // 90.00 income were wrongly counted as spending, it would look as if
      // spending had just crossed 80%.
      final overall = FakeBudgetRepository([
        Budget(
          id: 'bt',
          categoryId: null,
          amountMinor: 80000,
          period: BudgetPeriod.monthly,
          currencyCode: 'BDT',
          startDay: const CalendarDay(2026, 12, 1),
        ),
      ]);
      await openForm(tester, budgets: overall);
      await tester.tap(find.text('Income').last);
      await settle(tester);
      await saveFood(tester, '90');
      expect(budgetMessage, findsNothing);
      await afterwards(tester);
    });

    testWidgets('a problem checking budgets never stops the expense from '
        'being saved', (tester) async {
      final broken = foodBudget(60000);
      await openForm(tester, budgets: broken);
      broken.failReads = true; // the lookup breaks after the form opened
      final before = txs.items.length;
      await tester.enterText(amountBox(), '40');
      await tapSave(tester);
      expect(txs.items.length, before + 1);
      // The screen closed normally, without a "could not save" message.
      expect(find.byType(MoneyTab), findsOneWidget);
      expect(find.text('Could not save. Please try again.'), findsNothing);
      await afterwards(tester);
    });
  });

  group('in Bengali', () {
    testWidgets('the form reads in Bengali with Bengali digits', (
      tester,
    ) async {
      accounts = FakeAccountRepository.sample();
      txs = FakeTransactionRepository.sample(accounts);
      await openScreen(
        tester,
        AppRoutes.shell,
        size: phone,
        phoneLocale: const Locale('bn', 'BD'),
        accounts: accounts,
        transactions: txs,
      );
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('অর্থ'),
        ),
      );
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('লেনদেন যোগ করুন'));
      await settle(tester);
      expect(find.text('খরচ যোগ করুন'), findsOneWidget);
      expect(find.text('ক্যাটেগরি'), findsOneWidget);
      expect(find.text('আজ, ১৩ ডিসেম্বর'), findsOneWidget);
      expect(find.text('৫০০'), findsOneWidget);
    });
  });
}
