import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/finance/presentation/money_tab.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';
import 'package:lifeos/features/health/presentation/health_form_page.dart';
import 'package:lifeos/features/health/presentation/medicines_page.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/time/presentation/time_tab.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import '../goals/fakes.dart';

import 'package:lifeos/features/goals/presentation/goals_page.dart';

import '../health/fakes.dart';
import '../profile/fakes.dart';
import '../time/fakes.dart';

const today = CalendarDay(2026, 12, 13);

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openHome(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    FakeTimeRepository? time,
    FakeHealthRepository? health,
    FakeMedicineRepository? medicines,
    FakeAccountRepository? accounts,
    FakeTransactionRepository? transactions,
    FakeBudgetRepository? budgets,
    Set<AppModule>? modules,
    FakeGoalRepository? goals,
  }) async {
    final accountRepo = accounts ?? FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.shell,
      phoneLocale: locale,
      accounts: accountRepo,
      transactions:
          transactions ?? FakeTransactionRepository.sample(accountRepo),
      budgets: budgets ?? FakeBudgetRepository(),
      timeEntries: time ?? FakeTimeRepository(),
      health: health ?? FakeHealthRepository(),
      medicines: medicines ?? FakeMedicineRepository(),
      goals: goals,
      repository: modules == null
          ? null
          : (FakeProfileRepository()
              ..saved = UserProfile.defaults().copyWith(modules: modules)),
    );
    await settle(tester);
  }

  Finder card(String title) =>
      find.ancestor(of: find.text(title), matching: find.byType(InkWell));

  group('the greeting', () {
    testWidgets(
      'by the hour of the day (16:00 is the afternoon) and the date',
      (tester) async {
        await openHome(tester);
        expect(find.text('Good afternoon'), findsOneWidget);
        expect(find.text('13 December'), findsOneWidget);
      },
    );

    testWidgets('in Bengali', (tester) async {
      await openHome(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('শুভ অপরাহ্ন'), findsOneWidget);
      expect(find.text('১৩ ডিসেম্বর'), findsOneWidget);
    });
  });

  group('the money cards', () {
    testWidgets('spent today, in the user\'s currency only', (tester) async {
      await openHome(tester);
      // Today in taka (the dollar coffee is not added in).
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.text('690'), findsOneWidget);
    });

    testWidgets('nothing spent yet says so', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts),
      );
      expect(find.text('Nothing spent yet'), findsOneWidget);
    });

    testWidgets('the budget shows what is left, when there is one', (
      tester,
    ) async {
      await openHome(tester, budgets: FakeBudgetRepository.sample());
      expect(find.text('Budget'), findsOneWidget);
      expect(find.textContaining('left'), findsWidgets);
    });

    testWidgets('no budget, no budget card', (tester) async {
      await openHome(tester);
      expect(find.text('Budget'), findsNothing);
    });

    testWidgets('the card opens the Money tab', (tester) async {
      await openHome(tester);
      await tester.tap(card('Spent today'));
      await settle(tester);
      expect(find.byType(MoneyTab), findsOneWidget);
    });
  });

  group('the time card', () {
    testWidgets('time logged today', (tester) async {
      await openHome(tester, time: FakeTimeRepository.sample());
      expect(find.text('Time logged today'), findsOneWidget);
      expect(find.text('11h 30m'), findsOneWidget);
    });

    testWidgets('nothing logged says so, and the card opens the Time tab', (
      tester,
    ) async {
      await openHome(tester);
      expect(find.text('Nothing logged yet'), findsOneWidget);
      await tester.tap(card('Time logged today'));
      await settle(tester);
      expect(find.byType(TimeTab), findsOneWidget);
    });

    testWidgets('only today counts, not other days', (tester) async {
      await openHome(tester, time: FakeTimeRepository.sample());
      expect(find.text('12h 15m'), findsNothing, reason: 'that is the week');
    });
  });

  group('the sleep card', () {
    testWidgets('last night\'s sleep, in hours and minutes', (tester) async {
      await openHome(tester, health: FakeHealthRepository.sample());
      expect(find.text("Last night's sleep"), findsOneWidget);
      expect(find.text('7h 30m'), findsOneWidget);
    });

    testWidgets('no sleep recorded: an invitation that opens the form', (
      tester,
    ) async {
      await openHome(tester);
      expect(find.text("Add last night's sleep"), findsOneWidget);
      await tester.tap(card("Last night's sleep"));
      await settle(tester);
      expect(find.byType(HealthFormPage), findsOneWidget);
      expect(find.text('Add Sleep'), findsOneWidget);
    });

    testWidgets('an old sleep record is not last night', (tester) async {
      await openHome(
        tester,
        health: FakeHealthRepository([
          SleepRecord(
            id: 'old',
            note: null,
            startAt: DateTime.utc(2026, 12, 8, 17),
            endAt: DateTime.utc(2026, 12, 9, 1),
          ),
        ]),
      );
      expect(find.text("Add last night's sleep"), findsOneWidget);
    });

    testWidgets('a recorded sleep opens to be changed', (tester) async {
      await openHome(tester, health: FakeHealthRepository.sample());
      await tester.tap(card("Last night's sleep"));
      await settle(tester);
      expect(find.text('Change Sleep'), findsOneWidget);
    });
  });

  group('the medicines card', () {
    testWidgets('how many of today\'s doses are taken, opening the screen', (
      tester,
    ) async {
      await openHome(tester, medicines: FakeMedicineRepository.sample());
      expect(find.text('Medicines today'), findsOneWidget);
      expect(find.text('0 of 3 taken today'), findsOneWidget);
      await tester.tap(card('Medicines today'));
      await settle(tester);
      expect(find.byType(MedicinesPage), findsOneWidget);
    });

    testWidgets('nothing planned today: no card', (tester) async {
      await openHome(tester);
      expect(find.text('Medicines today'), findsNothing);
    });

    testWidgets('it follows what is taken', (tester) async {
      final meds = FakeMedicineRepository.sample();
      await openHome(tester, medicines: meds);
      await meds.setLog('m1', today, 480, DoseStatus.taken);
      await settle(tester);
      expect(find.text('1 of 3 taken today'), findsOneWidget);
    });
  });

  group('it updates by itself', () {
    testWidgets('a new time entry shows at once', (tester) async {
      final time = FakeTimeRepository();
      await openHome(tester, time: time);
      expect(find.text('Nothing logged yet'), findsOneWidget);
      await time.add(
        const TimeEntryDraft(
          categoryId: 'k-learning',
          topic: '',
          minutes: 90,
          day: today,
        ),
      );
      await settle(tester);
      expect(find.text('1h 30m'), findsOneWidget);
    });
  });

  group('only what the user turned on', () {
    testWidgets('without Money there is no spending card or expense button', (
      tester,
    ) async {
      await openHome(tester, modules: {AppModule.time, AppModule.health});
      expect(find.text('Spent today'), findsNothing);
      expect(find.text('Expense'), findsNothing);
      expect(find.text('Time logged today'), findsOneWidget);
    });

    testWidgets('without Time and Health, only Money', (tester) async {
      await openHome(tester, modules: {AppModule.money});
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.text('Time logged today'), findsNothing);
      expect(find.text("Last night's sleep"), findsNothing);
      expect(find.text('Medicines today'), findsNothing);
      expect(find.text('Meal'), findsNothing);
    });
  });

  group('the goals card', () {
    testWidgets('no goals: an invitation that opens Goals', (tester) async {
      await openHome(tester);
      expect(find.text('Goals'), findsOneWidget);
      expect(find.text('What you want to reach'), findsOneWidget);
      await tester.tap(card('Goals'));
      await settle(tester);
      expect(find.byType(GoalsPage), findsOneWidget);
    });

    testWidgets('how many goals are met right now', (tester) async {
      await openHome(
        tester,
        goals: FakeGoalRepository.sample(),
        time: FakeTimeRepository.sample(),
        health: FakeHealthRepository.sample(),
      );
      expect(find.text('2 of 3 goals met'), findsOneWidget);
    });
  });

  group('quick add', () {
    testWidgets('opens the expense form', (tester) async {
      await openHome(tester);
      await tester.tap(find.widgetWithText(ActionChip, 'Expense'));
      await settle(tester);
      expect(find.text('Add expense'), findsOneWidget);
    });

    testWidgets('opens the time form on today', (tester) async {
      await openHome(tester);
      await tester.tap(find.widgetWithText(ActionChip, 'Time'));
      await settle(tester);
      expect(find.text('Log time'), findsWidgets);
      expect(find.textContaining('Today, 13 December'), findsOneWidget);
    });

    testWidgets('opens the meal form', (tester) async {
      await openHome(tester);
      await tester.tap(find.widgetWithText(ActionChip, 'Meal'));
      await settle(tester);
      expect(find.text('Add meal'), findsWidgets);
    });
  });

  testWidgets('the settings button is still there', (tester) async {
    await openHome(tester);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
  });

  testWidgets('the bottom bar is unchanged', (tester) async {
    await openHome(tester);
    for (final t in ['Home', 'Money', 'Time', 'Health']) {
      expect(
        find.descendant(of: find.byType(AppBottomBar), matching: find.text(t)),
        findsOneWidget,
      );
    }
  });
}
