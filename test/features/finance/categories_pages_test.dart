import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/settings/settings_page.dart';
import 'package:lifeos/app/shell/shell_page.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/presentation/accounts_page.dart';
import 'package:lifeos/features/finance/presentation/categories_page.dart';
import 'package:lifeos/features/finance/presentation/category_form_page.dart';
import 'package:lifeos/features/finance/presentation/finance_labels.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<FakeCategoryRepository> openCategories(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    FakeCategoryRepository? categories,
  }) async {
    final repo = categories ?? FakeCategoryRepository.defaults();
    await openScreen(
      tester,
      AppRoutes.categories,
      categories: repo,
      phoneLocale: locale,
    );
    await settle(tester);
    return repo;
  }

  group('the list', () {
    testWidgets('expense categories first, with their translated names', (
      tester,
    ) async {
      await openCategories(tester);
      expect(find.byType(CategoriesPage), findsOneWidget);
      for (final name in ['Food', 'Groceries', 'Transport', 'Bills', 'Rent']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('Salary'), findsNothing, reason: 'that is income');
    });

    testWidgets('the Income tab shows income categories', (tester) async {
      await openCategories(tester);
      await tester.tap(find.text('Income'));
      await settle(tester);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Business'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
    });

    testWidgets('names follow the language', (tester) async {
      await openCategories(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('খাবার'), findsOneWidget);
      expect(find.text('বাজার'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
    });

    testWidgets('every built-in key has a label, and the lists agree', (
      tester,
    ) async {
      expect(
        DefaultCategories.all.map((c) => c.key).toList()..sort(),
        (builtInCategoryKeys.toList()..sort()),
        reason: 'the label list matches the defaults',
      );
    });
  });

  group('adding and changing', () {
    testWidgets('a new category with its own icon and colour', (tester) async {
      final repo = await openCategories(tester);
      await tester.tap(find.text('Add category').last);
      await settle(tester);
      expect(find.byType(CategoryFormPage), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Coffee');
      await tester.tap(find.bySemanticsLabel('pets'));
      await tester.tap(find.bySemanticsLabel('Colour 3'));
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);

      final made = repo.items.last;
      expect(made.name, 'Coffee');
      expect(made.type, CategoryType.expense);
      expect(made.iconKey, 'pets');
      expect(made.colorValue, CategoryStyle.colors[2]);
      expect(find.text('Coffee'), findsOneWidget);
    });

    testWidgets('on the Income tab a new category is an income category', (
      tester,
    ) async {
      final repo = await openCategories(tester);
      await tester.tap(find.text('Income'));
      await settle(tester);
      await tester.tap(find.text('Add category').last);
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Freelance');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(repo.items.last.type, CategoryType.income);
      expect(find.text('Freelance'), findsOneWidget);
    });

    testWidgets('an empty name is refused', (tester) async {
      final repo = await openCategories(tester);
      final before = repo.items.length;
      await tester.tap(find.text('Add category').last);
      await settle(tester);
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Please enter a name.'), findsOneWidget);
      expect(repo.items.length, before);
      expect(find.byType(CategoryFormPage), findsOneWidget);
    });

    testWidgets('a name already used in this tab is refused', (tester) async {
      final repo = await openCategories(tester);
      await tester.tap(find.text('Add category').last);
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      final after = repo.items.length;

      await tester.tap(find.text('Add category').last);
      await settle(tester);
      await tester.enterText(find.byType(TextField), ' tea ');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('You already have one with this name.'), findsOneWidget);
      expect(repo.items.length, after);
    });

    testWidgets('a built-in category: name is fixed, icon and colour change', (
      tester,
    ) async {
      final repo = await openCategories(tester);
      await tester.tap(find.text('Food'));
      await settle(tester);
      expect(find.byType(TextField), findsNothing, reason: 'name is fixed');
      expect(find.textContaining('Built-in category'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('home'));
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      final food = repo.items.firstWhere((c) => c.systemKey == 'food');
      expect(food.iconKey, 'home');
      expect(food.name, isNull);
    });

    testWidgets('hiding moves it to Hidden; showing again brings it back', (
      tester,
    ) async {
      final repo = await openCategories(tester);
      await tester.tap(find.text('Rent'));
      await settle(tester);
      await tester.ensureVisible(find.text('Hide category'));
      await tester.tap(find.text('Hide category'));
      await settle(tester);
      expect(
        repo.items.firstWhere((c) => c.systemKey == 'rent').archived,
        isTrue,
      );
      expect(find.text('Hidden'), findsOneWidget);

      await tester.tap(find.text('Rent'));
      await settle(tester);
      await tester.ensureVisible(find.text('Show again'));
      await tester.tap(find.text('Show again'));
      await settle(tester);
      expect(find.text('Hidden'), findsNothing);
      expect(
        repo.items.firstWhere((c) => c.systemKey == 'rent').archived,
        isFalse,
      );
    });
  });

  group('Settings and the way to it', () {
    testWidgets('Home has a settings button that opens Settings', (
      tester,
    ) async {
      await openScreen(tester, AppRoutes.shell);
      await settle(tester);
      expect(find.byType(ShellPage), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await settle(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
    });

    testWidgets('Settings leads to Accounts and to Categories', (tester) async {
      await openScreen(tester, AppRoutes.settings);
      await settle(tester);
      await tester.tap(find.text('Accounts'));
      await settle(tester);
      expect(find.byType(AccountsPage), findsOneWidget);
      Get.back<void>();
      await settle(tester);
      await tester.tap(find.text('Categories'));
      await settle(tester);
      expect(find.byType(CategoriesPage), findsOneWidget);
    });

    testWidgets('in Bengali', (tester) async {
      await openScreen(
        tester,
        AppRoutes.settings,
        phoneLocale: const Locale('bn', 'BD'),
      );
      await settle(tester);
      expect(find.text('সেটিংস'), findsOneWidget);
      expect(find.text('অ্যাকাউন্ট'), findsOneWidget);
      expect(find.text('ক্যাটেগরি'), findsOneWidget);
    });
  });
}
