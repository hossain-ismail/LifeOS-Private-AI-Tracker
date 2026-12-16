import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/health/domain/meal.dart';
import 'package:lifeos/features/health/presentation/meal_form_page.dart';
import 'package:lifeos/features/health/presentation/meals_page.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeMealRepository repo;

  Future<void> openMeals(
    WidgetTester tester, {
    FakeMealRepository? meals,
    Locale locale = const Locale('en', 'US'),
  }) async {
    repo = meals ?? FakeMealRepository.sample();
    await openScreen(tester, AppRoutes.shell, phoneLocale: locale, meals: repo);
    await settle(tester);
    final bn = locale.languageCode == 'bn';
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(bn ? 'স্বাস্থ্য' : 'Health'),
      ),
    );
    await settle(tester);
    await tester.tap(find.text(bn ? 'খাবারের খাতা' : 'Food log'));
    await settle(tester);
    expect(find.byType(MealsPage), findsOneWidget);
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(target);
    await settle(tester);
  }

  Finder search() => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == 'Search or type a food',
  );

  Future<void> openForm(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Add meal'));
    await settle(tester);
    expect(find.byType(MealFormPage), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await scrollTo(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
  }

  group('the food log', () {
    testWidgets('meals by day with their foods and time', (tester) async {
      await openMeals(tester);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Biryani, Soft drink'), findsOneWidget);
      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Dal, Roti'), findsOneWidget);
      expect(find.text("Tea, Mum's pitha"), findsOneWidget);
      // 09:00 UTC is 15:00 in Dhaka.
      expect(find.text('3:00 PM'), findsOneWidget);
    });

    testWidgets('newest day first', (tester) async {
      await openMeals(tester);
      expect(
        tester.getTopLeft(find.text('Today')).dy,
        lessThan(tester.getTopLeft(find.text('Yesterday')).dy),
      );
    });

    testWidgets('newest meal first within a day', (tester) async {
      await openMeals(tester);
      expect(
        tester.getTopLeft(find.text('Lunch')).dy,
        lessThan(tester.getTopLeft(find.text('Breakfast')).dy),
      );
    });

    testWidgets('nothing yet says so', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      expect(find.textContaining('No meals logged yet'), findsOneWidget);
    });

    testWidgets('foods follow the language; typed foods stay as typed', (
      tester,
    ) async {
      await openMeals(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('বিরিয়ানি, কোমল পানীয়'), findsOneWidget);
      expect(find.text("চা, Mum's pitha"), findsOneWidget);
      expect(find.text('৩:০০ PM'), findsOneWidget);
    });
  });

  group('adding a meal', () {
    testWidgets('search, tap a food, save', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.enterText(search(), 'biry');
      await tester.pump();
      await tester.tap(find.widgetWithText(ActionChip, 'Biryani'));
      await tester.pump();
      expect(find.widgetWithText(InputChip, 'Biryani'), findsOneWidget);
      await tester.tap(find.text('A lot'));
      await tester.pump();
      await save(tester);
      final m = repo.items.single;
      expect(m.items.single.foodKey, 'biryani');
      expect(m.items.single.tags, contains(FoodTag.highSalt));
      expect(m.amount, MealAmount.much);
      expect(m.eatenAt, testNow);
      expect(find.byType(MealsPage), findsOneWidget);
      expect(find.text('Biryani'), findsWidgets);
    });

    testWidgets('the meal starts as the one for the hour (16:00 is a snack)', (
      tester,
    ) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.enterText(search(), 'tea');
      await tester.pump();
      await tester.tap(find.widgetWithText(ActionChip, 'Tea'));
      await save(tester);
      expect(repo.items.single.type, MealType.snack);
    });

    testWidgets('the meal can be chosen', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.tap(find.text('Dinner'));
      await tester.enterText(search(), 'rice');
      await tester.pump();
      await tester.tap(find.widgetWithText(ActionChip, 'Rice'));
      await save(tester);
      expect(repo.items.single.type, MealType.dinner);
    });

    testWidgets('a food of your own, typed and added', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.enterText(search(), 'Shutki bhorta');
      await tester.pump();
      await tester.tap(find.widgetWithText(ActionChip, 'Add "Shutki bhorta"'));
      await tester.pump();
      expect(find.widgetWithText(InputChip, 'Shutki bhorta'), findsOneWidget);
      await save(tester);
      expect(repo.items.single.items.single.foodKey, isNull);
      expect(repo.items.single.items.single.name, 'Shutki bhorta');
    });

    testWidgets('something typed but not added is kept when saving', (
      tester,
    ) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.enterText(search(), 'Left-over curry');
      await save(tester);
      expect(repo.items.single.items.single.name, 'Left-over curry');
    });

    testWidgets('a food already in the meal is not offered again', (
      tester,
    ) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.enterText(search(), 'rice');
      await tester.pump();
      await tester.tap(find.widgetWithText(ActionChip, 'Rice'));
      await tester.pump();
      await tester.enterText(search(), 'rice');
      await tester.pump();
      expect(find.widgetWithText(ActionChip, 'Rice'), findsNothing);
      expect(find.textContaining('Add "'), findsNothing);
    });

    testWidgets('a food can be taken out again', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      for (final f in ['rice', 'dal']) {
        await tester.enterText(search(), f);
        await tester.pump();
        await tester.tap(find.byType(ActionChip).first);
        await tester.pump();
      }
      expect(find.byType(InputChip), findsNWidgets(2));
      await tester.tap(find.byTooltip('Remove Rice'));
      await tester.pump();
      expect(find.widgetWithText(InputChip, 'Rice'), findsNothing);
      expect(find.widgetWithText(InputChip, 'Dal'), findsOneWidget);
    });

    testWidgets('foods you typed before are offered', (tester) async {
      await openMeals(tester);
      await openForm(tester);
      expect(find.widgetWithText(ActionChip, "Mum's pitha"), findsOneWidget);
      await tester.tap(find.widgetWithText(ActionChip, "Mum's pitha"));
      await tester.pump();
      expect(find.widgetWithText(InputChip, "Mum's pitha"), findsOneWidget);
    });

    testWidgets('your own foods are filtered by what is typed', (tester) async {
      await openMeals(tester);
      await openForm(tester);
      await tester.enterText(search(), 'pit');
      await tester.pump();
      expect(find.widgetWithText(ActionChip, "Mum's pitha"), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Pitha'), findsOneWidget);
      await tester.enterText(search(), 'zzz');
      await tester.pump();
      expect(find.widgetWithText(ActionChip, "Mum's pitha"), findsNothing);
    });

    testWidgets('no foods: explained, nothing saved', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await save(tester);
      expect(find.text('Add at least one food.'), findsOneWidget);
      expect(repo.items, isEmpty);
      expect(find.byType(MealFormPage), findsOneWidget);
    });

    testWidgets('a too long name is explained', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      await tester.enterText(search(), 'x' * 41);
      await save(tester);
      expect(
        find.text('A food name can have at most 40 characters.'),
        findsOneWidget,
      );
      expect(repo.items, isEmpty);
    });

    testWidgets('a failed save keeps the form and says so', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      repo.failWrites = true;
      await tester.enterText(search(), 'rice');
      await tester.pump();
      await tester.tap(find.widgetWithText(ActionChip, 'Rice'));
      await save(tester);
      expect(find.text('Could not save. Please try again.'), findsOneWidget);
      expect(find.byType(MealFormPage), findsOneWidget);
    });
  });

  group('changing and deleting', () {
    Future<void> openLunch(WidgetTester tester) async {
      await openMeals(tester);
      await tester.tap(find.text('Biryani, Soft drink'));
      await settle(tester);
      expect(find.byType(MealFormPage), findsOneWidget);
    }

    testWidgets('the form shows what is saved', (tester) async {
      await openLunch(tester);
      expect(find.text('Change meal'), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Biryani'), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Soft drink'), findsOneWidget);
    });

    testWidgets('changing the foods saves them on the same meal', (
      tester,
    ) async {
      await openLunch(tester);
      await tester.tap(find.byTooltip('Remove Soft drink'));
      await tester.pump();
      await save(tester);
      final m = repo.items.firstWhere((m) => m.id == 'm1');
      expect(m.items.map((i) => i.name), ['Biryani']);
      expect(repo.items, hasLength(3));
    });

    testWidgets('delete asks first, then removes the meal', (tester) async {
      await openLunch(tester);
      await scrollTo(tester, find.text('Delete meal'));
      await tester.tap(find.text('Delete meal'));
      await settle(tester);
      expect(find.text('Delete this meal?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(repo.items, hasLength(3));
      await tester.tap(find.text('Delete meal'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await settle(tester);
      expect(repo.items.any((m) => m.id == 'm1'), isFalse);
      expect(find.byType(MealsPage), findsOneWidget);
    });

    testWidgets('adding has no delete button', (tester) async {
      await openMeals(tester, meals: FakeMealRepository());
      await openForm(tester);
      expect(find.text('Delete meal'), findsNothing);
    });
  });
}
