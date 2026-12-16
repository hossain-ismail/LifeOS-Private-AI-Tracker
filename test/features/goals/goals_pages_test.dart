import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/goals/presentation/goal_form_page.dart';
import 'package:lifeos/features/goals/presentation/goals_page.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/shared/widgets/soft_card.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import '../health/fakes.dart';
import '../profile/fakes.dart';
import '../time/fakes.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeGoalRepository repo;

  Future<void> openGoals(
    WidgetTester tester, {
    FakeGoalRepository? goals,
    Locale locale = const Locale('en', 'US'),
    Set<AppModule>? modules,
    FakeSettingsRepository? settings,
  }) async {
    repo = goals ?? FakeGoalRepository.sample();
    final accounts = FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.goals,
      phoneLocale: locale,
      goals: repo,
      accounts: accounts,
      transactions: FakeTransactionRepository.sample(accounts),
      timeEntries: FakeTimeRepository.sample(),
      health: FakeHealthRepository.sample(),
      settings: settings,
      repository: modules == null
          ? null
          : (FakeProfileRepository()
              ..saved = UserProfile.defaults().copyWith(modules: modules)),
    );
    await settle(tester);
    expect(find.byType(GoalsPage), findsOneWidget);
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

  Finder box(String hint) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == hint,
  );

  Future<void> openForm(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Add goal'));
    await settle(tester);
    expect(find.byType(GoalFormPage), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await scrollTo(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
  }

  group('the list', () {
    testWidgets('every goal with its period and its progress', (tester) async {
      await openGoals(tester);
      expect(find.text('Sleep'), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
      expect(find.text('Log time · Learning'), findsOneWidget);
      expect(find.text('Every week'), findsOneWidget);
      expect(find.text('Save money'), findsOneWidget);
      expect(find.text('Every month'), findsOneWidget);
    });

    testWidgets('the time goal counts only its category, this week', (
      tester,
    ) async {
      await openGoals(tester);
      // Learning this week (Saturday 12 to Friday 18): Kotlin 5h + Flutter 1h.
      // Dart on Friday 11 is last week's.
      expect(find.text('6h of 10h · 60%'), findsOneWidget);
      expect(find.text('4h left'), findsOneWidget);
    });

    testWidgets('a met goal says so and shows the real percent', (
      tester,
    ) async {
      await openGoals(tester);
      // Slept 7h 30m this morning against 7h.
      expect(find.text('7h 30m of 7h · 107%'), findsOneWidget);
      expect(find.text('Goal reached'), findsWidgets);
    });

    testWidgets('a summary of how many are met', (tester) async {
      await openGoals(tester);
      expect(find.text('2 of 3 goals met'), findsOneWidget);
    });

    testWidgets('the week follows the first day the user chose', (
      tester,
    ) async {
      await openGoals(
        tester,
        settings: FakeSettingsRepository()
          ..values[WeekStart.settingKey] = '${DateTime.monday}',
      );
      // Monday 7 to Sunday 13: Dart on Friday 11 now counts too (+2h).
      expect(find.text('8h of 10h · 80%'), findsOneWidget);
    });

    testWidgets('a goal with nothing done yet shows nothing reached', (
      tester,
    ) async {
      await openGoals(
        tester,
        goals: FakeGoalRepository([
          const Goal(
            id: 'x',
            metric: GoalMetric.exercise,
            period: GoalPeriod.weekly,
            target: 150,
            categoryId: null,
            currencyCode: null,
            startDay: CalendarDay(2026, 12, 1),
          ),
        ]),
      );
      expect(find.text('1h of 2h 30m · 40%'), findsOneWidget);
    });

    testWidgets('a saving goal when more was spent than earned says so', (
      tester,
    ) async {
      // The sample has a 12 dollar expense and no dollar income.
      await openGoals(
        tester,
        goals: FakeGoalRepository([
          const Goal(
            id: 'u',
            metric: GoalMetric.saving,
            period: GoalPeriod.monthly,
            target: 10000,
            categoryId: null,
            currencyCode: 'USD',
            startDay: CalendarDay(2026, 12, 1),
          ),
        ]),
      );
      expect(
        find.text('You spent more than you earned so far.'),
        findsOneWidget,
      );
      expect(find.textContaining('0 of'), findsWidgets);
      expect(find.text('Goal reached'), findsNothing);
    });

    testWidgets('the period sits at the right edge of the card', (
      tester,
    ) async {
      // A wide screen leaves room to see where the text sits.
      repo = FakeGoalRepository.sample();
      await openScreen(
        tester,
        AppRoutes.goals,
        size: const Size(600, 960),
        goals: repo,
        timeEntries: FakeTimeRepository.sample(),
        health: FakeHealthRepository.sample(),
      );
      await settle(tester);
      final card = tester.getRect(find.byType(SoftCard).first);
      final period = tester.getRect(find.text('Every day'));
      // The card's own padding is 14 logical pixels.
      expect(period.right, closeTo(card.right - 14, 2));
    });

    testWidgets('no goals: an invitation', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      expect(find.text('No goals yet. Tap + to set one.'), findsOneWidget);
      expect(find.textContaining('goals met'), findsNothing);
    });

    testWidgets('in Bengali: words and digits', (tester) async {
      await openGoals(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('প্রতিদিন'), findsOneWidget);
      expect(
        find.text('৭ ঘণ্টা ৩০ মিনিট'),
        findsNothing,
        reason: 'it is inside a longer line',
      );
      expect(find.textContaining('১০৭%'), findsOneWidget);
      expect(find.textContaining('৩-এর মধ্যে ২'), findsOneWidget);
    });

    testWidgets('a change in the records moves the progress', (tester) async {
      final time = FakeTimeRepository.sample();
      repo = FakeGoalRepository.sample();
      final accounts = FakeAccountRepository.sample();
      await openScreen(
        tester,
        AppRoutes.goals,
        goals: repo,
        accounts: accounts,
        transactions: FakeTransactionRepository.sample(accounts),
        timeEntries: time,
        health: FakeHealthRepository.sample(),
      );
      await settle(tester);
      expect(find.text('6h of 10h · 60%'), findsOneWidget);
      await time.add(
        const TimeEntryDraft(
          categoryId: 'k-learning',
          topic: '',
          minutes: 120,
          day: CalendarDay(2026, 12, 13),
        ),
      );
      await settle(tester);
      expect(find.text('8h of 10h · 80%'), findsOneWidget);
    });
  });

  group('adding a goal', () {
    testWidgets('sleep every day: saved as minutes', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      await tester.tap(find.text('Sleep'));
      await tester.tap(find.text('Every day'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '7h 30m');
      await save(tester);
      final g = repo.items.single;
      expect(
        [g.metric, g.period, g.target, g.categoryId, g.currencyCode],
        [GoalMetric.sleep, GoalPeriod.daily, 450, null, null],
      );
      expect(find.byType(GoalsPage), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
    });

    testWidgets('time, for one category', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      await tester.tap(find.text('Log time'));
      await tester.pump();
      await tester.tap(find.text('Reading'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '5h');
      await save(tester);
      final g = repo.items.single;
      expect(
        [g.metric, g.period, g.target, g.categoryId],
        [GoalMetric.timeLogged, GoalPeriod.weekly, 300, 'k-reading'],
      );
    });

    testWidgets('time, for all time logged', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      await tester.tap(find.text('Log time'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '20h');
      await save(tester);
      expect(repo.items.single.categoryId, isNull);
    });

    testWidgets(
      'saving money: an amount in the user\'s currency, in small units',
      (tester) async {
        await openGoals(tester, goals: FakeGoalRepository());
        await openForm(tester);
        await tester.tap(find.text('Save money'));
        await tester.tap(find.text('Every month'));
        await tester.pump();
        await tester.enterText(box('0'), '20000.50');
        await save(tester);
        final g = repo.items.single;
        expect(
          [g.metric, g.period, g.target, g.currencyCode],
          [GoalMetric.saving, GoalPeriod.monthly, 2000050, 'BDT'],
        );
        expect(g.startDay, const CalendarDay(2026, 12, 13));
      },
    );

    testWidgets('only a time goal offers categories', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      expect(find.text('Which time counts?'), findsNothing);
      await tester.tap(find.text('Log time'));
      await tester.pump();
      expect(find.text('Which time counts?'), findsOneWidget);
      expect(find.text('All time logged'), findsOneWidget);
      await tester.tap(find.text('Sleep'));
      await tester.pump();
      expect(find.text('Which time counts?'), findsNothing);
    });

    testWidgets('mistakes are explained and nothing is saved', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      await tester.tap(find.text('Sleep'));
      await tester.tap(find.text('Every day'));
      await tester.pump();
      for (final (text, message) in [
        ('', 'Enter how long, like 1h 30m.'),
        ('7', 'Write it with h or m, like 1h 30m or 90 min.'),
        ('0m', 'It must be at least 1 minute.'),
        ('25h', 'That is more than the time there is in that period.'),
      ]) {
        await tester.enterText(box('e.g. 1h 30m or 90 min'), text);
        await save(tester);
        expect(find.text(message), findsOneWidget, reason: '"$text"');
      }
      expect(repo.items, isEmpty);
    });

    testWidgets('25 hours is fine for a week', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      await tester.tap(find.text('Exercise'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '25h');
      await save(tester);
      expect(repo.items.single.target, 1500);
    });

    testWidgets('a money mistake is explained', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      await tester.tap(find.text('Save money'));
      await tester.pump();
      await save(tester);
      expect(find.textContaining('amount'), findsWidgets);
      expect(repo.items, isEmpty);
    });

    testWidgets('the same goal twice is refused', (tester) async {
      await openGoals(tester);
      await openForm(tester);
      await tester.tap(find.text('Sleep'));
      await tester.tap(find.text('Every day'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '8h');
      await save(tester);
      expect(find.text('You already have this goal.'), findsOneWidget);
      expect(repo.items, hasLength(3));
    });

    testWidgets('a failed save keeps the form and says so', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      repo.failWrites = true;
      await tester.tap(find.text('Sleep'));
      await tester.tap(find.text('Every day'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '7h');
      await save(tester);
      expect(find.text('Could not save. Please try again.'), findsOneWidget);
      expect(find.byType(GoalFormPage), findsOneWidget);
    });

    testWidgets('only the parts of the app that are on offer goals', (
      tester,
    ) async {
      repo = FakeGoalRepository();
      await openScreen(
        tester,
        AppRoutes.shell,
        goals: repo,
        repository: FakeProfileRepository()
          ..saved = UserProfile.defaults().copyWith(modules: {AppModule.time}),
      );
      await settle(tester);
      // Goals opens from Settings or Home, with the shell behind it.
      Get.toNamed<void>(AppRoutes.goals);
      await settle(tester);
      await openForm(tester);
      expect(find.text('Log time'), findsOneWidget);
      expect(find.text('Save money'), findsNothing);
      expect(find.text('Sleep'), findsNothing);
      expect(find.text('Exercise'), findsNothing);
    });
  });

  group('changing and deleting', () {
    Future<void> openSleep(WidgetTester tester) async {
      await openGoals(tester);
      await tester.tap(find.text('Every day'));
      await settle(tester);
      expect(find.byType(GoalFormPage), findsOneWidget);
    }

    testWidgets('the form shows what is saved and cannot change what it is', (
      tester,
    ) async {
      await openSleep(tester);
      expect(find.text('Change goal'), findsOneWidget);
      expect(
        tester.widget<TextField>(box('e.g. 1h 30m or 90 min')).controller!.text,
        '7h',
      );
      // Only its own kind and period are there.
      expect(find.text('Save money'), findsNothing);
      expect(find.text('Every week'), findsNothing);
    });

    testWidgets('a new target is saved on the same goal', (tester) async {
      await openSleep(tester);
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '8h');
      await save(tester);
      expect(repo.items, hasLength(3));
      expect(repo.items.firstWhere((g) => g.id == 'g1').target, 480);
      expect(find.text('7h 30m of 8h · 93%'), findsOneWidget);
    });

    testWidgets('a money goal shows its amount', (tester) async {
      await openGoals(tester);
      await tester.tap(find.text('Every month'));
      await settle(tester);
      expect(tester.widget<TextField>(box('0')).controller!.text, '20000');
    });

    testWidgets('delete asks first, then removes the goal', (tester) async {
      await openSleep(tester);
      await scrollTo(tester, find.text('Delete goal'));
      await tester.tap(find.text('Delete goal'));
      await settle(tester);
      expect(find.text('Delete this goal?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(repo.items, hasLength(3));
      await tester.tap(find.text('Delete goal'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await settle(tester);
      expect(repo.items.any((g) => g.id == 'g1'), isFalse);
      expect(find.byType(GoalsPage), findsOneWidget);
      expect(find.text('Every day'), findsNothing);
    });

    testWidgets('adding has no delete button', (tester) async {
      await openGoals(tester, goals: FakeGoalRepository());
      await openForm(tester);
      expect(find.text('Delete goal'), findsNothing);
    });
  });
}
