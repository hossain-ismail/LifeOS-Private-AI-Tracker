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
import 'package:lifeos/features/dashboard/presentation/dashboard_view.dart';
import 'package:lifeos/features/ai/chat/presentation/assistant_page.dart';
import 'package:lifeos/features/ai/chat/presentation/chat_controller.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/time/presentation/time_tab.dart';

import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/goals/presentation/goals_page.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import '../goals/fakes.dart';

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
    FakeSettingsRepository? settings,
    String? name,
  }) async {
    final accountRepo = accounts ?? FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.shell,
      quickAdd: true,
      phoneLocale: locale,
      accounts: accountRepo,
      transactions:
          transactions ?? FakeTransactionRepository.sample(accountRepo),
      budgets: budgets ?? FakeBudgetRepository(),
      timeEntries: time ?? FakeTimeRepository(),
      health: health ?? FakeHealthRepository(),
      medicines: medicines ?? FakeMedicineRepository(),
      goals: goals,
      settings: settings,
      repository: modules == null && name == null
          ? null
          : (FakeProfileRepository()
              ..saved = UserProfile.defaults()
                  .copyWith(modules: modules)
                  .withName(name)),
    );
    await settle(tester);
  }

  Transaction spentOn(FakeAccountRepository accounts, int day, int minor) =>
      Transaction(
        id: 'd$day',
        type: TransactionType.expense,
        accountId: accounts.items.first.id,
        categoryId: 'c-food',
        amountMinor: minor,
        direction: null,
        occurredAt: DateTime.utc(2026, 12, day, 6),
        note: null,
        transferGroupId: null,
        source: TransactionSource.manual,
        items: const [],
      );

  GlanceCard glance(WidgetTester tester, String title) => tester.widget(
    find.ancestor(of: find.text(title), matching: find.byType(GlanceCard)),
  );

  /// Scrolls to [finder] first: the page is longer than the screen.
  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    // The page builds its lower cards only when scrolled to.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find
            .descendant(
              of: find.byType(DashboardView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  group('the top of the page', () {
    testWidgets('the weekday, the date and the greeting', (tester) async {
      await openHome(tester);
      expect(find.text('Sunday, 13 December'), findsOneWidget);
      expect(find.text('Good afternoon'), findsOneWidget);
    });

    testWidgets('in Bengali', (tester) async {
      await openHome(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('রবিবার, ১৩ ডিসেম্বর'), findsOneWidget);
      expect(find.text('শুভ অপরাহ্ন'), findsOneWidget);
    });

    testWidgets('the name greets, and its initial opens Settings', (
      tester,
    ) async {
      await openHome(tester, name: 'rina');
      expect(find.text('Good afternoon, rina'), findsOneWidget);
      expect(find.text('R'), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    });

    testWidgets('without a name, a gear', (tester) async {
      await openHome(tester);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    });
  });

  group('the summary card', () {
    testWidgets('nothing recorded: says where to start, no numbers', (
      tester,
    ) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts),
      );
      expect(find.textContaining('Add your first expense'), findsOneWidget);
      expect(find.textContaining('may reach'), findsNothing);
      expect(find.text('Where is it going?'), findsNothing);
    });

    testWidgets('spending so far, and no forecast from too few records', (
      tester,
    ) async {
      final accounts = FakeAccountRepository.sample();
      final transactions = FakeTransactionRepository(accounts, [
        spentOn(accounts, 13, 25000),
      ]);
      await openHome(tester, accounts: accounts, transactions: transactions);
      expect(find.textContaining('Spent today ৳250'), findsOneWidget);
      expect(find.textContaining('A few more days'), findsOneWidget);
      expect(find.text('Why this forecast?'), findsNothing);
    });

    testWidgets('a forecast from a few days, said as "may"', (tester) async {
      final accounts = FakeAccountRepository.sample();
      final transactions = FakeTransactionRepository(accounts, [
        for (var d = 4; d <= 13; d++) spentOn(accounts, d, 10000),
      ]);
      await openHome(tester, accounts: accounts, transactions: transactions);
      // 1,000 spent and 18 days left at 100 a day.
      expect(find.textContaining('may reach about ৳2,800'), findsOneWidget);
      expect(find.text('Why this forecast?'), findsOneWidget);
    });

    for (final (chip, answer) in [
      ('Where is it going?', 'Where your money went this month'),
      ('This week', 'Where your money went this week'),
    ]) {
      testWidgets('"$chip" asks the assistant, which answers', (tester) async {
        await openHome(tester);
        await tapOn(tester, find.text(chip));
        expect(find.byType(AssistantPage), findsOneWidget);
        expect(Get.find<ChatController>().messages.last.text, contains(answer));
      });
    }

    testWidgets('the chips work in Bengali too', (tester) async {
      await openHome(tester, locale: const Locale('bn', 'BD'));
      await tapOn(tester, find.text('কোথায় যাচ্ছে?'));
      final chat = Get.find<ChatController>();
      expect(chat.messages.last.lines, isNotEmpty);
    });
  });

  group('the money card', () {
    testWidgets('spent today, in the user\'s currency only', (tester) async {
      await openHome(tester);
      final card = glance(tester, 'Money · today');
      expect(card.value, '৳690');
      expect(card.lines.single, startsWith('This month '));
      expect(card.fraction, isNull);
    });

    testWidgets('"this month" leaves out last month and other currencies', (
      tester,
    ) async {
      final accounts = FakeAccountRepository.sample();
      final dollars = accounts.items.firstWhere(
        (a) => a.currency.code != 'BDT',
      );
      Transaction at(String id, String account, DateTime on, int minor) =>
          Transaction(
            id: id,
            type: TransactionType.expense,
            accountId: account,
            categoryId: 'c-food',
            amountMinor: minor,
            direction: null,
            occurredAt: on,
            note: null,
            transferGroupId: null,
            source: TransactionSource.manual,
            items: const [],
          );
      final taka = accounts.items.first.id;
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts, [
          at('a', taka, DateTime.utc(2026, 12, 2, 6), 10000),
          at('b', taka, DateTime.utc(2026, 11, 2, 6), 70000),
          at('c', dollars.id, DateTime.utc(2026, 12, 2, 6), 90000),
        ]),
      );
      expect(glance(tester, 'Money · today').lines.single, 'This month ৳100');
    });

    testWidgets('nothing spent yet says so', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts),
      );
      expect(glance(tester, 'Money · today').value, 'Nothing spent yet');
    });

    testWidgets('with a budget: how much is used and left, with a bar', (
      tester,
    ) async {
      await openHome(tester, budgets: FakeBudgetRepository.sample());
      final card = glance(tester, 'Money · today');
      expect(card.lines.first, endsWith('% of budget used'));
      expect(card.lines.last, anyOf(endsWith(' left'), startsWith('Over by')));
      expect(card.fraction, isNotNull);
    });

    testWidgets('opens the Money tab', (tester) async {
      await openHome(tester);
      await tapOn(tester, find.text('Money · today'));
      expect(find.byType(MoneyTab), findsOneWidget);
    });
  });

  group('the time card', () {
    testWidgets('today\'s total and the two longest activities', (
      tester,
    ) async {
      await openHome(tester, time: FakeTimeRepository.sample());
      final card = glance(tester, 'Time · today');
      expect(card.value, '11h 30m');
      expect(card.lines, hasLength(2));
    });

    testWidgets('nothing logged says so, and opens the Time tab', (
      tester,
    ) async {
      await openHome(tester);
      expect(glance(tester, 'Time · today').value, 'Nothing logged yet');
      await tapOn(tester, find.text('Time · today'));
      expect(find.byType(TimeTab), findsOneWidget);
    });

    testWidgets('a new entry shows at once', (tester) async {
      final time = FakeTimeRepository();
      await openHome(tester, time: time);
      await time.add(
        const TimeEntryDraft(
          categoryId: 'k-learning',
          topic: '',
          minutes: 90,
          day: today,
        ),
      );
      await settle(tester);
      expect(glance(tester, 'Time · today').value, '1h 30m');
    });
  });

  group('the health card', () {
    testWidgets('doses taken and the next one, opening Medicines', (
      tester,
    ) async {
      final meds = FakeMedicineRepository.sample();
      await openHome(tester, medicines: meds);
      expect(glance(tester, 'Health').value, '0/3');
      await meds.setLog('m1', today, 480, DoseStatus.taken);
      await settle(tester);
      final card = glance(tester, 'Health');
      expect(card.value, '1/3');
      expect(card.lines.first, 'Doses taken today');
      expect(card.lines.last, startsWith('Next at '));
      expect(card.fraction, closeTo(1 / 3, 0.001));
      for (final slot in meds.medicines) {
        for (final time in slot.times) {
          await meds.setLog(slot.id, today, time, DoseStatus.taken);
        }
      }
      await settle(tester);
      expect(glance(tester, 'Health').lines.last, 'All taken');
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(GlanceCard),
          matching: find.text('Health'),
        ),
      );
      expect(find.byType(MedicinesPage), findsOneWidget);
    });

    testWidgets('no medicines: last night\'s sleep', (tester) async {
      await openHome(tester, health: FakeHealthRepository.sample());
      expect(glance(tester, "Last night's sleep").value, '7h 30m');
      await tapOn(tester, find.text("Last night's sleep"));
      expect(find.text('Change Sleep'), findsOneWidget);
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
      expect(
        glance(tester, "Last night's sleep").value,
        "Add last night's sleep",
      );
      await tapOn(tester, find.text("Last night's sleep"));
      expect(find.byType(HealthFormPage), findsOneWidget);
    });

    testWidgets('exercise: nothing yet, and it opens the form', (tester) async {
      await openHome(tester);
      expect(glance(tester, 'Exercise').value, 'Nothing yet');
      await tapOn(tester, find.text('Exercise'));
      expect(find.byType(HealthFormPage), findsOneWidget);
    });
  });

  group('the quick add box', () {
    testWidgets('opens the assistant chat, ready to write in', (tester) async {
      await openHome(tester);
      await tapOn(tester, find.textContaining('Write:'));
      expect(find.byType(AssistantPage), findsOneWidget);
      expect(find.byKey(const Key('chat_input')).hitTestable(), findsOne);
    });
  });

  group('no voice on Home', () {
    testWidgets('the quick box has no mic and does not ask to speak', (
      tester,
    ) async {
      await openHome(tester);
      await tester.scrollUntilVisible(
        find.textContaining('Write:'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(DashboardView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byIcon(Icons.mic), findsNothing);
      expect(find.textContaining('say'), findsNothing);
      expect(find.textContaining('Write:'), findsOneWidget);
    });
  });

  group('AI noticed', () {
    /// 13 December is the second day of a week starting on Saturday, so the
    /// week used here starts on Monday the 7th.
    FakeSettingsRepository mondayWeek() =>
        FakeSettingsRepository()..values[WeekStart.settingKey] = '1';

    FakeTransactionRepository moreFood(FakeAccountRepository accounts) =>
        FakeTransactionRepository(accounts, [
          spentOn(accounts, 1, 10000),
          spentOn(accounts, 8, 30000),
          spentOn(accounts, 9, 20000),
        ]);

    Finder line(String start) => find.textContaining(start);

    Future<void> show(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find
            .descendant(
              of: find.byType(DashboardView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await settle(tester);
    }

    testWidgets('a category that rose, and a tap opens Money', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: moreFood(accounts),
        settings: mondayWeek(),
      );
      await show(tester, line('spending is up'));
      expect(
        find.text(
          'Food spending is up this week: ৳500, against ৳100 in the same days '
          'last week.',
        ),
        findsOneWidget,
      );
      await tapOn(tester, line('spending is up'));
      expect(find.byType(MoneyTab).hitTestable(), findsOneWidget);
    });

    testWidgets('a weekly time goal, opening Goals', (tester) async {
      await openHome(tester, goals: FakeGoalRepository.sample());
      await show(tester, line('this week, '));
      expect(line('Learning: '), findsOneWidget);
      await tapOn(tester, line('Learning: '));
      expect(find.byType(GoalsPage), findsOneWidget);
    });

    testWidgets('a goal for all time is not called today\'s', (tester) async {
      await openHome(
        tester,
        goals: FakeGoalRepository([
          const Goal(
            id: 'all',
            metric: GoalMetric.timeLogged,
            period: GoalPeriod.weekly,
            target: 2400,
            categoryId: null,
            currencyCode: null,
            startDay: CalendarDay(2026, 12, 1),
          ),
        ]),
      );
      await show(tester, line('this week, '));
      expect(line('Time logged: '), findsOneWidget);
      expect(line('Time · today: '), findsNothing);
    });

    testWidgets('spending after short nights', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts, [
          for (var d = 1; d <= 10; d++)
            spentOn(accounts, d, d <= 5 ? 90000 : 50000),
        ]),
        health: FakeHealthRepository([
          for (var d = 1; d <= 10; d++)
            SleepRecord(
              id: 's$d',
              note: null,
              startAt: DateTime.utc(2026, 12, d - 1, d <= 5 ? 21 : 18),
              endAt: DateTime.utc(2026, 12, d, 1),
            ),
        ]),
      );
      await show(tester, line('After nights under 6 hours'));
      expect(line('about ৳900 a day, against ৳500'), findsOneWidget);
      expect(line('does not show that one causes'), findsOneWidget);
    });

    /// Ten nights, the first five short, with [minor] spent on each day.
    FakeHealthRepository shortThenLong() => FakeHealthRepository([
      for (var d = 1; d <= 10; d++)
        SleepRecord(
          id: 's$d',
          note: null,
          startAt: DateTime.utc(2026, 12, d - 1, d <= 5 ? 21 : 18),
          endAt: DateTime.utc(2026, 12, d, 1),
        ),
    ]);

    FakeTransactionRepository around(
      FakeAccountRepository accounts, {
      int extra = 0,
    }) => FakeTransactionRepository(accounts, [
      for (var d = 1; d <= 10; d++)
        spentOn(accounts, d, d <= 5 ? 90000 + (d == 1 ? extra : 0) : 50000),
    ]);

    testWidgets('the sleep averages are round figures', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: around(accounts, extra: 1700),
        health: shortThenLong(),
      );
      await show(tester, line('After nights under 6 hours'));
      // 903.40 on average.
      expect(line('about ৳903 a day'), findsOneWidget);
    });

    testWidgets('sleep and spending needs Money', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: around(accounts),
        health: shortThenLong(),
        modules: {AppModule.time, AppModule.health},
      );
      await show(tester, find.text('AI noticed'));
      expect(line('After nights'), findsNothing);
    });

    testWidgets('spending in another currency is not compared', (tester) async {
      final accounts = FakeAccountRepository.sample();
      Transaction dollars(int day, int minor) => Transaction(
        id: 'u$day',
        type: TransactionType.expense,
        accountId: 'a3',
        categoryId: 'c-food',
        amountMinor: minor,
        direction: null,
        occurredAt: DateTime.utc(2026, 12, day, 6),
        note: null,
        transferGroupId: null,
        source: TransactionSource.manual,
        items: const [],
      );
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts, [
          dollars(1, 10000),
          dollars(8, 30000),
          dollars(9, 20000),
        ]),
        settings: mondayWeek(),
      );
      await show(tester, find.text('AI noticed'));
      expect(line('spending is'), findsNothing);
    });

    testWidgets('only time goals are mentioned', (tester) async {
      await openHome(
        tester,
        goals: FakeGoalRepository([
          const Goal(
            id: 'w',
            metric: GoalMetric.exercise,
            period: GoalPeriod.weekly,
            target: 150,
            categoryId: null,
            currencyCode: null,
            startDay: today,
          ),
        ]),
      );
      await show(tester, find.text('AI noticed'));
      expect(line('this week'), findsNothing);
    });

    testWidgets('records but no pattern: says so', (tester) async {
      await openHome(tester);
      await show(tester, line('Nothing stands out yet'));
      expect(find.text('AI noticed'), findsOneWidget);
    });

    testWidgets('nothing recorded: no card at all', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts),
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await settle(tester);
      expect(find.text('AI noticed'), findsNothing);
    });

    testWidgets('without Money, nothing about spending', (tester) async {
      final accounts = FakeAccountRepository.sample();
      await openHome(
        tester,
        accounts: accounts,
        transactions: moreFood(accounts),
        settings: mondayWeek(),
        modules: {AppModule.time},
        goals: FakeGoalRepository.sample(),
      );
      await show(tester, line('Learning: '));
      expect(line('spending is'), findsNothing);
    });

    for (final size in testScreenSizes.values) {
      testWidgets('fits $size at large text in Bengali', (tester) async {
        final accounts = FakeAccountRepository.sample();
        await openScreen(
          tester,
          AppRoutes.shell,
          size: size,
          textScale: 2,
          phoneLocale: const Locale('bn', 'BD'),
          accounts: accounts,
          transactions: moreFood(accounts),
          settings: mondayWeek(),
          goals: FakeGoalRepository.sample(),
        );
        await settle(tester);
        await show(tester, line('খরচ বেড়েছে'));
        await show(tester, find.byIcon(Icons.flag_outlined));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('only what the user turned on', () {
    testWidgets('without Money: no money card, no spending words', (
      tester,
    ) async {
      await openHome(tester, modules: {AppModule.time, AppModule.health});
      expect(find.text('Money · today'), findsNothing);
      expect(find.textContaining('Spent today'), findsNothing);
      expect(find.text('Where is it going?'), findsNothing);
      expect(find.text('Time · today'), findsOneWidget);
    });

    testWidgets('only Money', (tester) async {
      await openHome(tester, modules: {AppModule.money});
      expect(find.text('Money · today'), findsOneWidget);
      expect(find.text('Time · today'), findsNothing);
      expect(find.text('Exercise'), findsNothing);
      expect(find.text("Last night's sleep"), findsNothing);
    });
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
