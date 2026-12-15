import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/presentation/budget_form_page.dart';
import 'package:lifeos/features/finance/presentation/budgets_page.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  const phone = Size(411, 914);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeBudgetRepository budgets;
  late FakeTransactionRepository txs;
  late FakeAccountRepository accounts;

  Future<void> openBudgets(
    WidgetTester tester, {
    FakeBudgetRepository? withBudgets,
    FakeSettingsRepository? settings,
    Locale locale = const Locale('en', 'US'),
    String route = AppRoutes.shell,
  }) async {
    accounts = FakeAccountRepository.sample();
    txs = FakeTransactionRepository.sample(accounts);
    budgets = withBudgets ?? FakeBudgetRepository.sample();
    await openScreen(
      tester,
      route,
      size: phone,
      phoneLocale: locale,
      accounts: accounts,
      transactions: txs,
      budgets: budgets,
      settings: settings,
    );
    await settle(tester);
    if (route == AppRoutes.shell) {
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(locale.languageCode == 'bn' ? 'অর্থ' : 'Money'),
        ),
      );
      await settle(tester);
      // The Budgets screen from the Money tab's card.
      await tester.tap(
        find.text(locale.languageCode == 'bn' ? 'বাজেট' : 'Budget'),
      );
      await settle(tester);
    }
    expect(find.byType(BudgetsPage), findsOneWidget);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  group('the month', () {
    testWidgets('the total budget: spent, limit, percent, what is left and the '
        'pace', (tester) async {
      await openBudgets(tester);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Total budget'), findsOneWidget);
      expect(find.text('৳690.00 / ৳30,000.00'), findsOneWidget);
      expect(find.text('2% used'), findsOneWidget);
      expect(find.text('৳29,310.00 left'), findsOneWidget);
      expect(
        find.text('Day 13 of 31 · on pace for about ৳1,645.38'),
        findsOneWidget,
      );
    });

    testWidgets('a category budget past 80% and one past 100%', (tester) async {
      await openBudgets(tester);
      expect(find.text('৳450.00 / ৳550.00'), findsOneWidget);
      expect(find.text('81% used'), findsOneWidget);
      expect(find.text('৳100.00 left'), findsOneWidget);

      expect(find.text('৳180.00 / ৳100.00'), findsOneWidget);
      expect(find.text('180% used'), findsOneWidget);
      expect(find.text('৳80.00 over'), findsOneWidget);
    });

    testWidgets('the fullest budget comes first', (tester) async {
      await openBudgets(tester);
      final groceries = tester.getRect(find.text('Groceries'));
      final food = tester.getRect(find.text('Food'));
      expect(groceries.top, lessThan(food.top));
    });

    testWidgets('no pace for a category budget (only the total shows it)', (
      tester,
    ) async {
      await openBudgets(tester);
      expect(find.textContaining('on pace'), findsOneWidget);
    });

    testWidgets('Bengali: words and digits', (tester) async {
      await openBudgets(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('ডিসেম্বর ২০২৬'), findsOneWidget);
      expect(find.text('মোট বাজেট'), findsOneWidget);
      expect(find.text('৳৬৯০.০০ / ৳৩০,০০০.০০'), findsOneWidget);
      expect(find.text('৳২৯,৩১০.০০ বাকি'), findsOneWidget);
      expect(find.text('২% খরচ হয়েছে'), findsOneWidget);
    });

    testWidgets('no budgets: says so', (tester) async {
      await openBudgets(
        tester,
        withBudgets: FakeBudgetRepository(),
        route: AppRoutes.budgets,
      );
      expect(find.textContaining('No budgets yet'), findsOneWidget);
    });
  });

  group('the week', () {
    testWidgets('weeks start on Saturday unless changed', (tester) async {
      await openBudgets(tester);
      await tester.tap(find.text('Weekly'));
      await settle(tester);
      expect(find.text('12 December – 18 December'), findsOneWidget);
      expect(find.text('৳690.00 / ৳10,000.00'), findsOneWidget);
      expect(
        find.text('Day 2 of 7'),
        findsOneWidget,
        reason: 'too early for a pace',
      );
      expect(
        find.text('Food'),
        findsNothing,
        reason: 'those budgets are monthly',
      );
    });

    testWidgets('a chosen first day of the week moves the week', (
      tester,
    ) async {
      final settings = FakeSettingsRepository()
        ..values[WeekStart.settingKey] = '${DateTime.monday}';
      await openBudgets(tester, settings: settings);
      await tester.tap(find.text('Weekly'));
      await settle(tester);
      expect(find.text('7 December – 13 December'), findsOneWidget);
      expect(find.text('Day 7 of 7'), findsOneWidget);
    });

    testWidgets('changing the setting while the screen is open updates it', (
      tester,
    ) async {
      final settings = FakeSettingsRepository();
      await openBudgets(tester, settings: settings);
      await tester.tap(find.text('Weekly'));
      await settle(tester);
      expect(find.text('12 December – 18 December'), findsOneWidget);
      await settings.set(WeekStart.settingKey, '${DateTime.sunday}');
      await settle(tester);
      expect(find.text('13 December – 19 December'), findsOneWidget);
    });
  });

  group('adding a budget', () {
    Future<void> openForm(WidgetTester tester) async {
      await tester.tap(find.text('Add budget').last);
      await settle(tester);
      expect(find.byType(BudgetFormPage), findsOneWidget);
    }

    testWidgets('an overall monthly limit is saved and shown', (tester) async {
      await openBudgets(
        tester,
        withBudgets: FakeBudgetRepository(),
        route: AppRoutes.budgets,
      );
      await openForm(tester);
      expect(
        find.text('All spending'),
        findsOneWidget,
        reason: 'the first choice',
      );
      await tester.enterText(find.byType(TextField), '30000');
      await tapVisible(tester, find.text('Save'));
      final saved = budgets.items.single;
      expect(saved.categoryId, isNull);
      expect(saved.amountMinor, 3000000);
      expect(saved.period, BudgetPeriod.monthly);
      expect(saved.currencyCode, 'BDT');
      expect(saved.startDay, const CalendarDay(2026, 12, 13));
      expect(find.text('Total budget'), findsOneWidget);
      expect(find.text('৳690.00 / ৳30,000.00'), findsOneWidget);
    });

    testWidgets('a category budget', (tester) async {
      await openBudgets(
        tester,
        withBudgets: FakeBudgetRepository(),
        route: AppRoutes.budgets,
      );
      await openForm(tester);
      await tester.tap(find.text('All spending'));
      await settle(tester);
      await tester.tap(find.text('Transport').last);
      await settle(tester);
      await tester.enterText(find.byType(TextField), '200.50');
      await tapVisible(tester, find.text('Save'));
      expect(budgets.items.single.categoryId, 'c-transport');
      expect(budgets.items.single.amountMinor, 20050);
      expect(find.text('৳60.00 / ৳200.50'), findsOneWidget);
    });

    testWidgets('what already has a monthly budget is not offered again', (
      tester,
    ) async {
      await openBudgets(tester);
      await openForm(tester);
      // Everything-spending, Food and Groceries have monthly budgets already,
      // so the first choice is a free category.
      expect(find.text('All spending'), findsNothing);
      await tester.tap(find.byIcon(Icons.expand_more).first);
      await settle(tester);
      expect(find.text('Food'), findsNothing);
      expect(find.text('Groceries'), findsNothing);
      expect(find.text('Transport'), findsWidgets);
    });

    testWidgets('switching to Weekly offers what has no weekly budget', (
      tester,
    ) async {
      await openBudgets(tester);
      await openForm(tester);
      await tester.tap(find.text('Weekly').last);
      await settle(tester);
      // Food has a monthly budget but no weekly one.
      expect(find.text('Food'), findsOneWidget);
    });

    testWidgets('amount mistakes are explained and nothing is saved', (
      tester,
    ) async {
      await openBudgets(
        tester,
        withBudgets: FakeBudgetRepository(),
        route: AppRoutes.budgets,
      );
      await openForm(tester);
      for (final entry in {
        '': 'Enter an amount like 250 or 250.50.',
        '0': 'Enter an amount above zero.',
        '1.234': 'Use at most two digits after the point.',
        '99999999999': 'That amount is too large.',
      }.entries) {
        await tester.enterText(find.byType(TextField), entry.key);
        await tapVisible(tester, find.text('Save'));
        expect(
          find.text(entry.value),
          findsOneWidget,
          reason: '"${entry.key}"',
        );
      }
      expect(budgets.items, isEmpty);
    });
  });

  group('changing a budget', () {
    testWidgets('the form shows what is saved and fixes what it is for', (
      tester,
    ) async {
      await openBudgets(tester);
      await tester.tap(find.text('Food'));
      await settle(tester);
      expect(find.text('Edit budget'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '550.00',
      );
      expect(
        find.textContaining('Only the limit can be changed'),
        findsOneWidget,
      );
      expect(find.text('Monthly'), findsNothing, reason: 'the period is fixed');
    });

    testWidgets('a new limit is saved and the screen follows', (tester) async {
      await openBudgets(tester);
      await tester.tap(find.text('Food'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '600');
      await tapVisible(tester, find.text('Save'));
      expect(budgets.items.firstWhere((b) => b.id == 'b2').amountMinor, 60000);
      expect(find.text('৳450.00 / ৳600.00'), findsOneWidget);
      expect(find.text('75% used'), findsOneWidget);
    });

    testWidgets('delete asks first; Cancel keeps it', (tester) async {
      await openBudgets(tester);
      await tester.tap(find.text('Food'));
      await settle(tester);
      await tapVisible(tester, find.text('Delete budget'));
      expect(find.text('Delete this budget?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(budgets.items.any((b) => b.id == 'b2'), isTrue);
    });

    testWidgets('confirming deletes it and the transactions stay', (
      tester,
    ) async {
      await openBudgets(tester);
      await tester.tap(find.text('Food'));
      await settle(tester);
      await tapVisible(tester, find.text('Delete budget'));
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(budgets.items.any((b) => b.id == 'b2'), isFalse);
      expect(find.text('৳450.00 / ৳550.00'), findsNothing);
      expect(txs.items.length, 9, reason: 'no transaction was touched');
    });
  });

  group('the Money tab', () {
    Future<void> openMoney(WidgetTester tester, FakeBudgetRepository b) async {
      accounts = FakeAccountRepository.sample();
      txs = FakeTransactionRepository.sample(accounts);
      budgets = b;
      await openScreen(
        tester,
        AppRoutes.shell,
        size: phone,
        accounts: accounts,
        transactions: txs,
        budgets: b,
      );
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('Money'),
        ),
      );
      await settle(tester);
    }

    testWidgets('shows this month\'s overall budget', (tester) async {
      await openMoney(tester, FakeBudgetRepository.sample());
      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('৳690.00 / ৳30,000.00'), findsOneWidget);
    });

    testWidgets('falls back to the weekly one when there is no monthly '
        'overall budget', (tester) async {
      final only = FakeBudgetRepository([
        FakeBudgetRepository.sample().items.firstWhere((b) => b.id == 'b4'),
      ]);
      await openMoney(tester, only);
      expect(find.text('Budget · Weekly'), findsOneWidget);
      expect(find.text('৳690.00 / ৳10,000.00'), findsOneWidget);
    });

    testWidgets('invites you to set one when there is none', (tester) async {
      await openMoney(tester, FakeBudgetRepository());
      expect(find.text('Set a budget'), findsOneWidget);
      await tester.tap(find.text('Set a budget'));
      await settle(tester);
      expect(find.byType(BudgetsPage), findsOneWidget);
    });

    testWidgets('only category budgets: the card still invites an overall '
        'one', (tester) async {
      final categoryOnly = FakeBudgetRepository([
        FakeBudgetRepository.sample().items.firstWhere((b) => b.id == 'b2'),
      ]);
      await openMoney(tester, categoryOnly);
      expect(find.text('Set a budget'), findsOneWidget);
    });
  });

  group('Settings', () {
    testWidgets('has a Budgets row', (tester) async {
      await openScreen(
        tester,
        AppRoutes.settings,
        size: phone,
        budgets: FakeBudgetRepository.sample(),
      );
      await settle(tester);
      await tester.tap(find.text('Budgets'));
      await settle(tester);
      expect(find.byType(BudgetsPage), findsOneWidget);
    });
  });
}
