import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/presentation/account_form_page.dart';
import 'package:lifeos/features/finance/presentation/accounts_page.dart';
import 'package:lifeos/features/profile/domain/currency.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }

  Future<FakeAccountRepository> openAccounts(
    WidgetTester tester, {
    FakeAccountRepository? accounts,
    Locale locale = const Locale('en', 'US'),
  }) async {
    final repo = accounts ?? FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.accounts,
      accounts: repo,
      phoneLocale: locale,
    );
    await settle(tester);
    return repo;
  }

  group('the list', () {
    testWidgets('shows accounts, their types and balances with two decimals', (
      tester,
    ) async {
      await openAccounts(tester);
      expect(find.byType(AccountsPage), findsOneWidget);
      expect(find.text('bKash'), findsOneWidget);
      expect(find.text('Mobile banking'), findsOneWidget);
      expect(find.text('৳8,420.00'), findsOneWidget);
      expect(find.text('DBBL'), findsOneWidget);
      expect(find.text('৳31,000.00'), findsOneWidget);
    });

    testWidgets('even a short balance sits at the right edge of its row', (
      tester,
    ) async {
      await openAccounts(tester);
      // "Old wallet" has ৳0.00, a short text that does not fill its space.
      final row = tester.getRect(
        find
            .ancestor(
              of: find.text('Old wallet'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      final amount = tester.getRect(find.text('৳0.00'));
      // The row has 14 of padding at each side.
      expect(amount.right, closeTo(row.right - 14, 1.5));
    });

    testWidgets('the total is per currency and never mixes them', (
      tester,
    ) async {
      await openAccounts(tester);
      // 8,420 + 31,000 taka; the dollars are listed apart.
      expect(find.text('Total · BDT accounts'), findsOneWidget);
      expect(find.text('৳39,420.00'), findsOneWidget);
      expect(find.text(r'Also: $120.00'), findsOneWidget);
    });

    testWidgets('an archived account is in its own section and not in the '
        'total', (tester) async {
      await openAccounts(tester);
      expect(find.text('Archived'), findsOneWidget);
      expect(find.text('Old wallet'), findsOneWidget);
    });

    testWidgets('no accounts: says so, and has no total card', (tester) async {
      await openAccounts(tester, accounts: FakeAccountRepository());
      expect(find.textContaining('No accounts yet'), findsOneWidget);
      expect(find.textContaining('Total ·'), findsNothing);
    });

    testWidgets('Bengali: words and digits', (tester) async {
      await openAccounts(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('মোবাইল ব্যাংকিং'), findsOneWidget);
      expect(find.text('৳৮,৪২০.০০'), findsOneWidget);
      expect(find.text('মোট · BDT অ্যাকাউন্ট'), findsOneWidget);
      expect(find.text(r'এছাড়াও: $১২০.০০'), findsOneWidget);
    });

    testWidgets('the live list changes when an account is added elsewhere', (
      tester,
    ) async {
      final repo = await openAccounts(tester);
      await repo.add(
        const AccountDraft(
          name: 'Nagad',
          type: AccountType.mobile,
          currency: Currencies.bdt,
        ),
      );
      await settle(tester);
      expect(find.text('Nagad'), findsOneWidget);
    });
  });

  group('adding an account', () {
    Future<void> openForm(WidgetTester tester) async {
      await tester.tap(find.text('Add account').last);
      await settle(tester);
      expect(find.byType(AccountFormPage), findsOneWidget);
    }

    testWidgets('type, name and opening balance are saved, then back to the '
        'list', (tester) async {
      final repo = await openAccounts(tester);
      await openForm(tester);

      await tester.tap(find.text('Bank'));
      await tester.enterText(find.byType(TextField).at(0), '  City   Bank ');
      await tester.enterText(find.byType(TextField).at(1), '1,234.5');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);

      final saved = repo.items.last;
      expect(saved.name, 'City Bank');
      expect(saved.type, AccountType.bank);
      expect(saved.openingBalanceMinor, 123450);
      expect(saved.currency, Currencies.bdt);
      expect(find.byType(AccountsPage), findsOneWidget);
      expect(find.text('City Bank'), findsOneWidget);
      expect(find.text('৳1,234.50'), findsOneWidget);
    });

    testWidgets('an empty opening balance means zero', (tester) async {
      final repo = await openAccounts(tester);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'Wallet');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(repo.items.last.openingBalanceMinor, 0);
    });

    testWidgets('a minus sign means money owed', (tester) async {
      final repo = await openAccounts(tester);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'Credit card');
      await tester.enterText(find.byType(TextField).at(1), '-500');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(repo.items.last.openingBalanceMinor, -50000);
    });

    testWidgets('Bengali digits are understood', (tester) async {
      final repo = await openAccounts(tester);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'নগদ');
      await tester.enterText(find.byType(TextField).at(1), '১২৩.৪৫');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(repo.items.last.openingBalanceMinor, 12345);
    });

    testWidgets('a suggestion fills the name', (tester) async {
      await openAccounts(tester);
      await openForm(tester);
      expect(find.text('Nagad'), findsOneWidget);
      await tester.tap(find.text('Nagad'));
      await tester.pump();
      final name = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(name.controller!.text, 'Nagad');
    });

    testWidgets('suggestions follow the currency: none for yen', (
      tester,
    ) async {
      await openAccounts(tester);
      await openForm(tester);
      await tester.ensureVisible(find.textContaining('BDT'));
      await tester.tap(find.textContaining('BDT').first);
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'yen');
      await settle(tester);
      await tester.tap(find.textContaining('Japanese yen').first);
      await settle(tester);
      expect(find.text('Nagad'), findsNothing);
      expect(find.text('Suggested:'), findsNothing);
    });

    testWidgets('an empty name shows a message and saves nothing', (
      tester,
    ) async {
      final repo = await openAccounts(tester);
      await openForm(tester);
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Please enter a name.'), findsOneWidget);
      expect(repo.addCalls, 0);
      expect(find.byType(AccountFormPage), findsOneWidget);
    });

    testWidgets('a name already in use is refused', (tester) async {
      final repo = await openAccounts(tester);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'BKASH');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('You already have one with this name.'), findsOneWidget);
      expect(repo.addCalls, 0);
    });

    testWidgets('a name that is too long is refused with the limit', (
      tester,
    ) async {
      await openAccounts(tester);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'x' * 41);
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Use at most 40 characters.'), findsOneWidget);
    });

    testWidgets('amounts that are not valid show what is wrong', (
      tester,
    ) async {
      final repo = await openAccounts(tester);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'Test');

      for (final entry in {
        'abc': 'Enter an amount like 250 or 250.50.',
        '1.234': 'Use at most two digits after the point.',
        '99999999999': 'That amount is too large.',
      }.entries) {
        await tester.enterText(find.byType(TextField).at(1), entry.key);
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await settle(tester);
        expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      }
      expect(repo.addCalls, 0);
    });

    testWidgets('typing again clears the message', (tester) async {
      await openAccounts(tester);
      await openForm(tester);
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Please enter a name.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'a');
      await tester.pump();
      expect(find.text('Please enter a name.'), findsNothing);
    });

    testWidgets('the form is in Bengali too', (tester) async {
      await openAccounts(tester, locale: const Locale('bn', 'BD'));
      await tester.tap(find.text('অ্যাকাউন্ট যোগ করুন').last);
      await settle(tester);
      expect(find.text('শুরুর জমা'), findsOneWidget);
      expect(find.text('সংরক্ষণ করুন'), findsOneWidget);
      await tester.ensureVisible(find.text('সংরক্ষণ করুন'));
      await tester.tap(find.text('সংরক্ষণ করুন'));
      await settle(tester);
      expect(find.text('একটি নাম লিখুন।'), findsOneWidget);
    });
  });

  group('changing an account', () {
    Future<void> openEdit(WidgetTester tester, String name) async {
      await tester.tap(find.text(name));
      await settle(tester);
      expect(find.byType(AccountFormPage), findsOneWidget);
    }

    testWidgets('the form starts with what is saved', (tester) async {
      await openAccounts(tester);
      await openEdit(tester, 'bKash');
      expect(find.text('Edit account'), findsOneWidget);
      final name = tester.widget<TextField>(find.byType(TextField).at(0));
      final opening = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(name.controller!.text, 'bKash');
      expect(opening.controller!.text, '8420.00');
    });

    testWidgets('a new name and opening balance are saved', (tester) async {
      final repo = await openAccounts(tester);
      await openEdit(tester, 'bKash');
      await tester.enterText(find.byType(TextField).at(0), 'bKash personal');
      await tester.enterText(find.byType(TextField).at(1), '9000');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      final saved = repo.items.firstWhere((a) => a.id == 'a1');
      expect(saved.name, 'bKash personal');
      expect(saved.openingBalanceMinor, 900000);
      expect(find.text('৳9,000.00'), findsOneWidget);
    });

    testWidgets('saving a change to an archived account keeps it archived', (
      tester,
    ) async {
      final repo = await openAccounts(tester);
      await openEdit(tester, 'Old wallet');
      await tester.enterText(find.byType(TextField).at(0), 'Old wallet 2');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      final saved = repo.items.firstWhere((a) => a.id == 'a4');
      expect(saved.name, 'Old wallet 2');
      expect(saved.archived, isTrue);
    });

    testWidgets('editing offers no name suggestions', (tester) async {
      await openAccounts(tester);
      await openEdit(tester, 'DBBL');
      expect(find.text('Suggested:'), findsNothing);
      expect(find.text('Nagad'), findsNothing);
    });

    testWidgets('the currency cannot be changed', (tester) async {
      await openAccounts(tester);
      await openEdit(tester, 'PayPal');
      expect(
        find.text('The currency cannot be changed after the account is made.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.expand_more), findsNothing);
    });

    testWidgets('archiving moves the account to the archived section', (
      tester,
    ) async {
      final repo = await openAccounts(tester);
      await openEdit(tester, 'DBBL');
      await tester.ensureVisible(find.text('Archive account'));
      await tester.tap(find.text('Archive account'));
      await settle(tester);
      expect(repo.items.firstWhere((a) => a.id == 'a2').archived, isTrue);
      expect(find.byType(AccountsPage), findsOneWidget);
      // Its money no longer counts in the total.
      expect(find.text('৳8,420.00'), findsNWidgets(2));
      expect(find.text('Total · BDT accounts'), findsOneWidget);
    });

    testWidgets('an archived account can be brought back', (tester) async {
      final repo = await openAccounts(tester);
      await openEdit(tester, 'Old wallet');
      await tester.ensureVisible(find.text('Bring it back'));
      await tester.tap(find.text('Bring it back'));
      await settle(tester);
      expect(repo.items.firstWhere((a) => a.id == 'a4').archived, isFalse);
      expect(find.text('Archived'), findsNothing);
    });

    testWidgets('renaming to another account\'s name is refused', (
      tester,
    ) async {
      final repo = await openAccounts(tester);
      await openEdit(tester, 'DBBL');
      await tester.enterText(find.byType(TextField).at(0), 'bkash');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('You already have one with this name.'), findsOneWidget);
      expect(repo.items.firstWhere((a) => a.id == 'a2').name, 'DBBL');
    });
  });
}
