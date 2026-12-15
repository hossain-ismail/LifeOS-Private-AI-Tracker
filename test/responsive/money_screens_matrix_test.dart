import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/app_side_rail.dart';
import 'package:lifeos/features/finance/presentation/budget_form_page.dart';
import 'package:lifeos/features/finance/presentation/budgets_page.dart';
import 'package:lifeos/features/finance/presentation/money_tab.dart';
import 'package:lifeos/features/finance/presentation/reports_controller.dart';
import 'package:lifeos/features/finance/presentation/reports_page.dart';
import 'package:lifeos/shared/widgets/segmented_choice.dart';
import 'package:lifeos/features/finance/presentation/transaction_form_page.dart';

import '../features/finance/fakes.dart';
import '../support/open_screen.dart';

/// The money screens (the tab, the form for each kind, the product sheet)
/// at every size, at normal and double text, in both languages, light and
/// dark. A layout overflow is an exception, so "no exception" means it fits.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openMoney(
    WidgetTester tester,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    final accounts = FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.shell,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      accounts: accounts,
      transactions: FakeTransactionRepository.sample(accounts),
      budgets: FakeBudgetRepository.sample(),
    );
    await settle(tester);
    final nav = find.byType(AppBottomBar).evaluate().isNotEmpty
        ? find.byType(AppBottomBar)
        : find.byType(AppSideRail);
    await tester.tap(
      find.descendant(of: nav, matching: find.text(bengali ? 'অর্থ' : 'Money')),
    );
    await settle(tester);
    expect(find.byType(MoneyTab), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Money tab');
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';

        testWidgets('Money tab · $label', (tester) async {
          await openMoney(tester, size.value, scale: scale, bengali: bengali);

          // Every control a person taps is at least 48 high and wide.
          for (final name
              in bengali
                  ? ['আগের মাস', 'খুঁজুন', 'লেনদেন যোগ করুন']
                  : ['Previous month', 'Search', 'Add transaction']) {
            final rect = tester.getRect(find.bySemanticsLabel(name).first);
            expect(rect.height, greaterThanOrEqualTo(47.9), reason: name);
            expect(rect.width, greaterThanOrEqualTo(47.9), reason: name);
          }

          // Search and filter change what is shown: still no overflow.
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'খুঁজুন' : 'Search'),
          );
          await settle(tester);
          await tester.enterText(find.byType(TextField), 'b');
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'search');
        });

        testWidgets('Add expense · $label', (tester) async {
          await openMoney(tester, size.value, scale: scale, bengali: bengali);
          await tester.tap(
            find.bySemanticsLabel(
              bengali ? 'লেনদেন যোগ করুন' : 'Add transaction',
            ),
          );
          await settle(tester);
          expect(find.byType(TransactionFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'form');

          await scrollTo(tester, find.text(bengali ? 'সংরক্ষণ করুন' : 'Save'));
          final save = tester.getRect(
            find.text(bengali ? 'সংরক্ষণ করুন' : 'Save'),
          );
          expect(
            (Offset.zero & size.value).contains(save.center),
            isTrue,
            reason: 'Save is on the screen after scrolling',
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('Change an expense with products · $label', (tester) async {
          await openMoney(tester, size.value, scale: scale, bengali: bengali);
          await scrollTo(tester, find.text(bengali ? 'বাজার' : 'Groceries'));
          await tester.tap(find.text(bengali ? 'বাজার' : 'Groceries'));
          await settle(tester);
          expect(find.byType(TransactionFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'form with products');

          // The product sheet.
          await scrollTo(tester, find.text('Eggs'));
          await tester.tap(find.text('Eggs'));
          await settle(tester);
          expect(find.byType(BottomSheet), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'product sheet');
        });

        testWidgets('Budgets and their forms · $label', (tester) async {
          await openMoney(tester, size.value, scale: scale, bengali: bengali);
          // The Money tab's budget card opens the Budgets screen.
          await tester.tap(find.text(bengali ? 'বাজেট' : 'Budget'));
          await settle(tester);
          expect(find.byType(BudgetsPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'Budgets screen');

          // Weekly view too.
          await tester.tap(find.text(bengali ? 'সাপ্তাহিক' : 'Weekly'));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'weekly');
          await tester.tap(find.text(bengali ? 'মাসিক' : 'Monthly'));
          await settle(tester);

          // Add form.
          await tester.tap(
            find
                .bySemanticsLabel(bengali ? 'বাজেট যোগ করুন' : 'Add budget')
                .first,
          );
          await settle(tester);
          expect(find.byType(BudgetFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'add form');
          await scrollTo(tester, find.text(bengali ? 'সংরক্ষণ করুন' : 'Save'));
          expect(tester.takeException(), isNull);
          Get.back<void>();
          await settle(tester);

          // Change form (with delete).
          await scrollTo(tester, find.text(bengali ? 'খাবার' : 'Food'));
          await tester.tap(find.text(bengali ? 'খাবার' : 'Food'));
          await settle(tester);
          expect(find.byType(BudgetFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'edit form');
        });

        testWidgets('Reports · $label', (tester) async {
          await openMoney(tester, size.value, scale: scale, bengali: bengali);
          // The Money tab's Reports card.
          final link = find.text(bengali ? 'রিপোর্ট' : 'Reports');
          await scrollTo(tester, link);
          await tester.tap(link);
          await settle(tester);
          expect(find.byType(ReportsPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'Spending tab');

          for (final tab
              in bengali
                  ? ['আয়', 'জমা', 'খরচ']
                  : ['Income', 'Savings', 'Spending']) {
            await tester.drag(
              find.byType(ListView).last,
              const Offset(0, 3000),
            );
            await settle(tester);
            // The tab control itself (in Bengali the savings summary has a
            // row with the same word as the Spending tab).
            await tester.tap(
              find.descendant(
                of: find.byType(SegmentedChoice<ReportTab>),
                matching: find.text(tab),
              ),
            );
            await settle(tester);
            expect(tester.takeException(), isNull, reason: tab);
            await scrollTo(
              tester,
              find.text(
                bengali
                    ? 'মাসিক ${tab == 'আয়'
                          ? 'আয়'
                          : tab == 'জমা'
                          ? 'জমা'
                          : 'খরচ'}'
                    : 'Monthly ${tab == 'Income'
                          ? 'income'
                          : tab == 'Savings'
                          ? 'savings'
                          : 'spending'}',
              ),
            );
            expect(tester.takeException(), isNull, reason: '$tab months');
          }

          // An earlier month, with its own data (back to the top first).
          await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
          await settle(tester);
          await tester.tap(
            find
                .bySemanticsLabel(bengali ? 'আগের মাস' : 'Previous month')
                .first,
          );
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'earlier month');
        });

        testWidgets('Change a transfer · $label', (tester) async {
          await openMoney(tester, size.value, scale: scale, bengali: bengali);
          await scrollTo(tester, find.textContaining('→'));
          await tester.tap(find.textContaining('→'));
          await settle(tester);
          expect(find.byType(TransactionFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'transfer form');
        });
      }
    }
  }

  for (final size in [
    testScreenSizes['small phone 320x568']!,
    testScreenSizes['phone sideways 914x411']!,
    testScreenSizes['10-inch tablet 820x1180']!,
  ]) {
    testWidgets(
      'dark · ${size.width.toInt()}x${size.height.toInt()} · text ×2 · বাংলা',
      (tester) async {
        await openMoney(
          tester,
          size,
          scale: 2,
          bengali: true,
          brightness: Brightness.dark,
        );
        await tester.tap(find.bySemanticsLabel('লেনদেন যোগ করুন'));
        await settle(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
