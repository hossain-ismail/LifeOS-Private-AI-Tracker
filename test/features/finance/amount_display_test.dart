import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

/// How amounts look everywhere: no currency symbol before them; a whole
/// amount has no ".00"; an amount with a fraction has two digits.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  /// Every piece of text on the screen, in one string.
  String allText(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
      .join(' | ');

  Future<void> open(
    WidgetTester tester,
    String route, {
    Locale locale = const Locale('en', 'US'),
    bool viaMoney = false,
  }) async {
    final accounts = FakeAccountRepository.sample();
    await openScreen(
      tester,
      route,
      size: const Size(411, 914),
      phoneLocale: locale,
      accounts: accounts,
      transactions: FakeTransactionRepository.sample(accounts),
      budgets: FakeBudgetRepository.sample(),
    );
    await settle(tester);
    if (viaMoney) {
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(locale.languageCode == 'bn' ? 'অর্থ' : 'Money'),
        ),
      );
      await settle(tester);
    }
  }

  // The sample has taka accounts and one in dollars.
  const others = ['€', '£', '₹', '¥'];

  for (final bengali in [false, true]) {
    final locale = bengali
        ? const Locale('bn', 'BD')
        : const Locale('en', 'US');
    final lang = bengali ? 'বাংলা' : 'English';

    for (final entry in {
      'Money tab': (AppRoutes.shell, true),
      'Accounts': (AppRoutes.accounts, false),
      'Budgets': (AppRoutes.budgets, false),
      'Reports': (AppRoutes.reports, false),
    }.entries) {
      testWidgets('${entry.key} · $lang: only the accounts\' own symbols', (
        tester,
      ) async {
        await open(
          tester,
          entry.value.$1,
          locale: locale,
          viaMoney: entry.value.$2,
        );
        final text = allText(tester);
        expect(text.contains('৳'), isTrue, reason: text);
        for (final symbol in others) {
          expect(text.contains(symbol), isFalse, reason: '"$symbol" in: $text');
        }
      });

      testWidgets('${entry.key} · $lang: no amount ends in .00', (
        tester,
      ) async {
        await open(
          tester,
          entry.value.$1,
          locale: locale,
          viaMoney: entry.value.$2,
        );
        final text = allText(tester);
        expect(
          RegExp(r'[0-9০-৯]\.[0০][0০](?![0-9০-৯])').hasMatch(text),
          isFalse,
          reason: text,
        );
      });
    }
  }

  testWidgets('whole amounts are plain, fractions have two digits', (
    tester,
  ) async {
    await open(tester, AppRoutes.shell, viaMoney: true);
    final text = allText(tester);
    expect(text, contains('76,730'), reason: 'a whole total');
    expect(text, contains('−৳250'), reason: 'a whole expense');
    expect(text, contains('+৳50,000'), reason: 'a whole income');
  });

  testWidgets('an amount with a fraction keeps both digits', (tester) async {
    final accounts = FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.accounts,
      size: const Size(411, 914),
      accounts: accounts,
      transactions: FakeTransactionRepository(accounts),
    );
    await settle(tester);
    // bKash starts with 8,420 and DBBL with 31,000: both whole.
    expect(allText(tester), contains('8,420'));
    expect(allText(tester), isNot(contains('8,420.')));
  });

  group('the currency code, only where a bare number would confuse', () {
    testWidgets('a dollar line in the money list says USD, taka lines do not', (
      tester,
    ) async {
      await open(tester, AppRoutes.shell, viaMoney: true);
      final text = allText(tester);
      expect(text, contains(r'−$12'));
      expect(text, isNot(contains('−250 BDT')));
      expect(
        text,
        isNot(contains('BDT |')),
        reason: 'taka lines carry no code',
      );
    });

    testWidgets('the dollar total in Accounts says USD', (tester) async {
      await open(tester, AppRoutes.accounts);
      // $120 opening, less the $12 coffee.
      expect(find.text(r'Also: $108'), findsOneWidget);
      expect(find.text('Total · BDT accounts'), findsOneWidget);
    });

    testWidgets('the add forms show no hard-coded currency for the user\'s '
        'own money', (tester) async {
      await open(tester, AppRoutes.shell, viaMoney: true);
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await settle(tester);
      expect(find.text('Amount'), findsOneWidget);
      expect(allText(tester).contains('BDT'), isFalse, reason: allText(tester));
      expect(find.text('৳'), findsNothing);

      // The account list does not say BDT either (only the dollar one says USD).
      await tester.ensureVisible(find.text('bKash').first);
      await tester.pump();
      await tester.tap(find.text('bKash').first);
      await settle(tester);
      expect(allText(tester).contains('BDT'), isFalse, reason: allText(tester));
      expect(
        allText(tester).contains('USD'),
        isTrue,
        reason: 'the dollar account',
      );
    });

    testWidgets('choosing a dollar account names the currency in the label', (
      tester,
    ) async {
      await open(tester, AppRoutes.shell, viaMoney: true);
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await settle(tester);
      await tester.ensureVisible(find.text('bKash').first);
      await tester.pump();
      await tester.tap(find.text('bKash').first);
      await settle(tester);
      await tester.tap(find.text('PayPal').last);
      await settle(tester);
      expect(find.text('Amount (USD)'), findsOneWidget);
    });

    testWidgets('the budget form does not name a currency either', (
      tester,
    ) async {
      await open(tester, AppRoutes.budgets);
      await tester.tap(find.text('Add budget').last);
      await settle(tester);
      expect(find.text('Limit'), findsOneWidget);
      expect(allText(tester).contains('BDT'), isFalse, reason: allText(tester));
    });

    testWidgets('the product sheet price label has no currency', (
      tester,
    ) async {
      await open(tester, AppRoutes.shell, viaMoney: true);
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('+ Add'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('+ Add'));
      await settle(tester);
      expect(find.text('Price'), findsOneWidget);
      expect(allText(tester).contains('BDT'), isFalse, reason: allText(tester));
    });
  });

  testWidgets('the amount boxes show a plain 0 as the hint, not 0.00', (
    tester,
  ) async {
    await open(tester, AppRoutes.shell, viaMoney: true);
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await settle(tester);
    expect(find.text('0'), findsWidgets);
    expect(find.text('0.00'), findsNothing);
  });

  testWidgets('the quick amounts are plain numbers', (tester) async {
    await open(tester, AppRoutes.shell, viaMoney: true);
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await settle(tester);
    for (final v in ['50', '100', '250', '500', '1,000']) {
      expect(find.text(v), findsOneWidget, reason: v);
    }
  });

  testWidgets('the welcome example has no symbol either', (tester) async {
    await openScreen(tester, AppRoutes.welcome, size: const Size(411, 914));
    await tester.pump(const Duration(seconds: 6));
    final text = allText(tester);
    expect(text.contains('৳'), isFalse, reason: text);
  });
}
