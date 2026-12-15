import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';
import 'package:lifeos/features/time/domain/learning_goal.dart';
import 'package:lifeos/features/time/presentation/charts/stacked_bar_chart.dart';
import 'package:lifeos/features/time/presentation/time_reports_page.dart';

import 'package:lifeos/shared/widgets/soft_card.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeSettingsRepository settings;

  /// Opens the reports through the Time tab's card, like a user does.
  Future<void> openReports(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    int? goal,
    Map<String, String> extra = const {},
    Size size = const Size(411, 914),
    bool viaTab = true,
  }) async {
    settings = FakeSettingsRepository()..values.addAll(extra);
    if (goal != null) settings.values[LearningGoal.settingKey] = '$goal';
    await openScreen(
      tester,
      viaTab ? AppRoutes.shell : AppRoutes.timeReports,
      size: size,
      phoneLocale: locale,
      timeEntries: FakeTimeRepository.sample(),
      settings: settings,
    );
    await settle(tester);
    if (viaTab) {
      final bn = locale.languageCode == 'bn';
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(bn ? 'সময়' : 'Time'),
        ),
      );
      await settle(tester);
      await tester.tap(find.text(bn ? 'সময়ের রিপোর্ট' : 'Time reports'));
      await settle(tester);
    }
    expect(find.byType(TimeReportsPage), findsOneWidget);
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

  group('the week', () {
    testWidgets('the range, the total and the change from last week', (
      tester,
    ) async {
      await openReports(tester);
      expect(find.text('12 December – 18 December'), findsOneWidget);
      expect(find.text('12h 15m'), findsOneWidget);
      // 12h 15m against 2h the week before.
      expect(find.text('↑ 512% vs last week'), findsOneWidget);
    });

    testWidgets('seven day names under the chart', (tester) async {
      await openReports(tester);
      expect(find.byType(StackedBarChart), findsOneWidget);
      for (final d in ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
        expect(find.text(d), findsOneWidget, reason: d);
      }
    });

    testWidgets('a screen reader gets the whole chart in words', (
      tester,
    ) async {
      await openReports(tester);
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'Time by day: Sat 45m, Sun 11h 30m, Mon 0m, .*Most: Sun 11h 30m\.',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the legend names only categories with time', (tester) async {
      await openReports(tester);
      // Names appear in the legend and in the breakdown below it.
      expect(find.text('Learning'), findsNWidgets(2));
      expect(find.text('Side project'), findsNothing);
      expect(find.text('Other'), findsNothing);
    });

    testWidgets('earlier week: its own total, no comparison without data', (
      tester,
    ) async {
      await openReports(tester);
      await tester.tap(find.bySemanticsLabel('Previous week'));
      await settle(tester);
      // Saturday 5 to Friday 11 December: only Friday's Dart, 2h.
      expect(find.text('5 December – 11 December'), findsOneWidget);
      expect(find.text('Dart'), findsOneWidget);
      expect(find.textContaining('vs last week'), findsNothing);
      expect(find.text('2h'), findsWidgets);
    });

    testWidgets('an empty week says so and shows no breakdown', (tester) async {
      await openReports(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.bySemanticsLabel('Previous week'));
        await settle(tester);
      }
      expect(find.text('Nothing logged in this week.'), findsOneWidget);
      expect(find.text('By category and topic'), findsNothing);
      expect(find.byType(StackedBarChart), findsNothing);
    });

    testWidgets('you cannot go to a week that has not started', (tester) async {
      await openReports(tester);
      await tester.tap(find.bySemanticsLabel('Next week'));
      await settle(tester);
      expect(find.text('12 December – 18 December'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous week'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Next week'));
      await settle(tester);
      expect(find.text('12 December – 18 December'), findsOneWidget);
    });

    testWidgets('follows the first day of the week the user chose', (
      tester,
    ) async {
      await openReports(
        tester,
        extra: {WeekStart.settingKey: '${DateTime.monday}'},
      );
      // Monday 7 to Sunday 13: 11h 30m + 45m + 2h.
      expect(find.text('7 December – 13 December'), findsOneWidget);
      expect(find.text('14h 15m'), findsOneWidget);
    });
  });

  group('by category and topic', () {
    testWidgets('biggest category first, with its share and its topics', (
      tester,
    ) async {
      await openReports(tester);
      await scrollTo(tester, find.text('By category and topic'));
      // 6h of 12h 15m is 49%; the four shares add up to 100.
      expect(find.text('6h · 49%'), findsOneWidget);
      expect(find.text('4h · 33%'), findsOneWidget);
      expect(find.text('1h 30m · 12%'), findsOneWidget);
      expect(find.text('45m · 6%'), findsOneWidget);
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('5h'), findsWidgets);
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Code review'), findsOneWidget);
      expect(find.text('Book'), findsOneWidget);
    });

    testWidgets('the category total sits at the right edge, like its topics', (
      tester,
    ) async {
      // A wide screen leaves room to see where the text sits in its slot.
      await openReports(tester, size: const Size(600, 960), viaTab: false);
      await scrollTo(tester, find.text('Book'));
      // The shortest total, which a misplaced text would show most clearly.
      final card = find.ancestor(
        of: find.text('45m · 6%'),
        matching: find.byType(SoftCard),
      );
      final header = tester.getRect(find.text('45m · 6%'));
      final topic = tester.getRect(
        find.descendant(of: card, matching: find.text('45m')),
      );
      expect(header.right, closeTo(topic.right, 1.0));
    });

    testWidgets('the thin bars are as long as the shares they show', (
      tester,
    ) async {
      await openReports(tester);
      await scrollTo(tester, find.text('By category and topic'));
      await scrollTo(tester, find.text('Book'));
      final widths = tester
          .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .map((b) => b.widthFactor)
          .toList();
      expect(widths, [0.49, 0.33, 0.12, 0.06]);
    });

    testWidgets('lines with no topic are shown as "No topic"', (tester) async {
      await openReports(tester);
      await scrollTo(tester, find.text('No topic'));
      expect(find.text('No topic'), findsOneWidget);
    });

    testWidgets('each category card is one sentence to a screen reader', (
      tester,
    ) async {
      await openReports(tester);
      await scrollTo(tester, find.text('By category and topic'));
      expect(find.bySemanticsLabel('Learning: 6h, 49%'), findsOneWidget);
    });

    testWidgets('in Bengali: digits, words and short day names', (
      tester,
    ) async {
      await openReports(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('১২ ঘণ্টা ১৫ মিনিট'), findsOneWidget);
      expect(find.text('↑ গত সপ্তাহের চেয়ে ৫১২% বেশি'), findsOneWidget);
      expect(find.text('শনি'), findsOneWidget);
      expect(find.text('রবি'), findsOneWidget);
      await scrollTo(tester, find.text('ক্যাটেগরি ও বিষয় অনুযায়ী'));
      expect(find.text('৬ ঘণ্টা · ৪৯%'), findsOneWidget);
      expect(find.text('বিষয় নেই'), findsOneWidget);
    });
  });

  group('the weekly learning goal', () {
    Future<void> openGoalDialog(WidgetTester tester) async {
      await scrollTo(tester, find.text('Set a weekly goal'));
      await tester.tap(find.text('Set a weekly goal'));
      await settle(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
    }

    testWidgets('without a goal, an invitation to set one', (tester) async {
      await openReports(tester);
      await scrollTo(tester, find.text('Set a weekly goal'));
      expect(find.text('Set a weekly goal'), findsOneWidget);
      expect(find.text('Goal reached'), findsNothing);
    });

    testWidgets('setting a goal shows the progress at once', (tester) async {
      await openReports(tester);
      await openGoalDialog(tester);
      await tester.enterText(find.byType(TextField).last, '10h');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      expect(settings.values[LearningGoal.settingKey], '600');
      await scrollTo(tester, find.text('Weekly learning goal'));
      // Learning this week: 6h of 10h.
      expect(find.text('6h of 10h · 60%'), findsOneWidget);
      expect(find.text('4h left'), findsOneWidget);
    });

    testWidgets('only learning counts, not other categories', (tester) async {
      await openReports(tester, goal: 600);
      await scrollTo(tester, find.text('Weekly learning goal'));
      // The week has 12h 15m in all, but 6h of it is learning.
      expect(find.text('6h of 10h · 60%'), findsOneWidget);
    });

    testWidgets('the goal bar is as full as the progress, and never fuller', (
      tester,
    ) async {
      double bar(WidgetTester tester) => tester
          .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .map((b) => b.widthFactor!)
          .first;
      await openReports(tester, goal: 600);
      await scrollTo(tester, find.text('Weekly learning goal'));
      expect(bar(tester), 0.6); // 6h of 10h
    });

    testWidgets('a passed goal fills the bar but not beyond', (tester) async {
      await openReports(tester, goal: 300);
      await scrollTo(tester, find.text('Weekly learning goal'));
      // The goal card is above the category cards, so its bar is the first.
      final first = tester
          .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .map((b) => b.widthFactor!)
          .first;
      expect(first, 1.0); // 120%, drawn as full
    });

    testWidgets('a goal that is passed says it is reached', (tester) async {
      await openReports(tester, goal: 300);
      await scrollTo(tester, find.text('Weekly learning goal'));
      expect(find.text('6h of 5h · 120%'), findsOneWidget);
      expect(find.text('Goal reached'), findsOneWidget);
      expect(find.textContaining('left'), findsNothing);
    });

    testWidgets('the goal is compared with the week being looked at', (
      tester,
    ) async {
      await openReports(tester, goal: 600);
      await tester.tap(find.bySemanticsLabel('Previous week'));
      await settle(tester);
      await scrollTo(tester, find.text('Weekly learning goal'));
      // That week: Dart 2h of learning.
      expect(find.text('2h of 10h · 20%'), findsOneWidget);
      expect(find.text('8h left'), findsOneWidget);
    });

    testWidgets('a goal can be changed and removed', (tester) async {
      await openReports(tester, goal: 600);
      await scrollTo(tester, find.text('Weekly learning goal'));
      await tester.tap(find.text('Weekly learning goal'));
      await settle(tester);
      // The box shows what is saved.
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        '10h',
      );
      await tester.enterText(find.byType(TextField).last, '12h');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      expect(settings.values[LearningGoal.settingKey], '720');
      await tester.tap(find.text('Weekly learning goal'));
      await settle(tester);
      await tester.tap(find.text('Remove goal'));
      await settle(tester);
      expect(settings.values[LearningGoal.settingKey], '0');
      await scrollTo(tester, find.text('Set a weekly goal'));
      expect(find.text('Set a weekly goal'), findsOneWidget);
    });

    testWidgets('bad goals are explained and nothing is saved', (tester) async {
      await openReports(tester);
      await openGoalDialog(tester);
      for (final (text, message) in [
        ('', 'Enter how long, like 1h 30m.'),
        ('10', 'Write it with h or m, like 1h 30m or 90 min.'),
        ('0h', 'It must be at least 1 minute.'),
        ('169h', 'A week has only 168 hours.'),
      ]) {
        await tester.enterText(find.byType(TextField).last, text);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await settle(tester);
        expect(find.text(message), findsOneWidget, reason: '"$text"');
      }
      expect(settings.values.containsKey(LearningGoal.settingKey), isFalse);
      // A whole week is fine.
      await tester.enterText(find.byType(TextField).last, '168h');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      expect(settings.values[LearningGoal.settingKey], '10080');
    });

    testWidgets('cancel keeps things as they were', (tester) async {
      await openReports(tester, goal: 600);
      await scrollTo(tester, find.text('Weekly learning goal'));
      await tester.tap(find.text('Weekly learning goal'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, '1h');
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(settings.values[LearningGoal.settingKey], '600');
    });
  });
}
