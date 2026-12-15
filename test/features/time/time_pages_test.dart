import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/time/presentation/time_form_page.dart';
import 'package:lifeos/features/time/presentation/time_tab.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import 'package:lifeos/features/settings/domain/week_start.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeTimeRepository repo;
  late FakeActivityCategoryRepository categories;

  Future<void> openTime(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    FakeTimeRepository? entries,
    FakeSettingsRepository? settings,
  }) async {
    repo = entries ?? FakeTimeRepository.sample();
    categories = FakeActivityCategoryRepository.defaults();
    await openScreen(
      tester,
      AppRoutes.shell,
      phoneLocale: locale,
      timeEntries: repo,
      activityCategories: categories,
      settings: settings,
    );
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(locale.languageCode == 'bn' ? 'সময়' : 'Time'),
      ),
    );
    await settle(tester);
    expect(find.byType(TimeTab), findsOneWidget);
  }

  Future<void> openForm(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Log time'));
    await settle(tester);
    expect(find.byType(TimeFormPage), findsOneWidget);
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
    // Scrolling stops as soon as the widget is built, maybe still off
    // screen: bring it fully into view.
    await tester.ensureVisible(target);
    // Let the scroll's own momentum finish, so positions are final.
    await settle(tester);
  }

  /// A text box of the form, found by its hint (scrolling drops boxes that
  /// are off screen, so a position would shift).
  Finder field(String label) => find.byWidgetPredicate(
    (w) =>
        w is TextField &&
        w.decoration?.hintText ==
            switch (label) {
              'How long' => 'e.g. 1h 30m or 90 min',
              'Topic' => 'e.g. Kotlin (optional)',
              _ => 'Optional',
            },
  );

  Future<void> save(WidgetTester tester) async {
    await scrollTo(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
  }

  group('the Time tab', () {
    testWidgets('shows the day, its total and the week', (tester) async {
      await openTime(tester);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('11h 30m'), findsOneWidget);
      expect(find.text('This week · 12h 15m'), findsOneWidget);
    });

    testWidgets('groups the lines by category with a total each', (
      tester,
    ) async {
      await openTime(tester);
      expect(find.text('Learning'), findsOneWidget);
      expect(find.text('6h'), findsOneWidget); // 5h + 1h
      expect(find.text('Coding'), findsOneWidget);
      expect(find.text('Office work'), findsWidgets);
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('5h'), findsOneWidget);
      expect(find.text('Coroutines'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('1h'), findsOneWidget);
      expect(find.text('Code review'), findsOneWidget);
      expect(find.text('1h 30m'), findsWidgets);
      // A line with no topic is named after its category.
      expect(find.text('4h'), findsNWidgets(2)); // header and line
      // A category with nothing on this day is not listed.
      expect(find.text('Reading'), findsNothing);
    });

    testWidgets('going back a day shows that day; the week stays the same', (
      tester,
    ) async {
      await openTime(tester);
      await tester.tap(find.bySemanticsLabel('Previous day'));
      await settle(tester);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Book'), findsOneWidget);
      expect(find.text('45m'), findsWidgets);
      expect(find.text('This week · 12h 15m'), findsOneWidget);
      expect(find.text('Kotlin'), findsNothing);
    });

    testWidgets('an earlier week has its own total', (tester) async {
      await openTime(tester);
      await tester.tap(find.bySemanticsLabel('Previous day'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Previous day'));
      await settle(tester);
      // 11 December is a Friday: the week before (Saturday 5 to Friday 11).
      expect(find.text('11 December'), findsOneWidget);
      expect(find.text('Dart'), findsOneWidget);
      expect(find.text('This week · 2h'), findsOneWidget);
    });

    testWidgets('the week follows the first day of the week the user chose', (
      tester,
    ) async {
      final settings = FakeSettingsRepository()
        ..values[WeekStart.settingKey] = '${DateTime.monday}';
      await openTime(tester, settings: settings);
      // Monday 7 to Sunday 13 December: 11h 30m + 45m + 2h (Friday's Dart).
      expect(find.text('This week · 14h 15m'), findsOneWidget);
      // Changing the setting changes the week at once.
      await settings.set(WeekStart.settingKey, '${DateTime.sunday}');
      await settle(tester);
      // Sunday 13 to Saturday 19 December: only today.
      expect(find.text('This week · 11h 30m'), findsOneWidget);
    });

    testWidgets('a day with nothing says so', (tester) async {
      await openTime(tester);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.bySemanticsLabel('Previous day'));
        await settle(tester);
      }
      expect(find.textContaining('Nothing logged'), findsOneWidget);
      expect(find.text('0m'), findsWidgets);
    });

    testWidgets('you cannot go past today', (tester) async {
      await openTime(tester);
      await tester.tap(find.bySemanticsLabel('Next day'));
      await settle(tester);
      expect(find.text('Today'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous day'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Next day'));
      await settle(tester);
      expect(find.text('Today'), findsOneWidget);
    });

    testWidgets('in Bengali, digits and words', (tester) async {
      await openTime(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('১১ ঘণ্টা ৩০ মিনিট'), findsOneWidget);
      expect(find.text('এই সপ্তাহে · ১২ ঘণ্টা ১৫ মিনিট'), findsOneWidget);
      expect(find.text('শেখা'), findsOneWidget);
      expect(find.text('৫ ঘণ্টা'), findsOneWidget);
    });

    testWidgets('a new entry appears at once', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '2h');
      await tester.tap(find.text('Reading'));
      await tester.pump();
      await save(tester);
      expect(find.byType(TimeTab), findsOneWidget);
      expect(find.text('13h 30m'), findsOneWidget);
      // A heading, and a line with no topic named after its category.
      expect(find.text('Reading'), findsNWidgets(2));
    });
  });

  group('the log form: reading what is typed', () {
    testWidgets('shows how the text is understood', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '1.5h');
      await tester.pump();
      expect(find.text('= 1h 30m'), findsOneWidget);
      await tester.enterText(field('How long'), '90 min');
      await tester.pump();
      expect(find.text('= 1h 30m'), findsOneWidget);
      await tester.enterText(field('How long'), '২ ঘণ্টা');
      await tester.pump();
      expect(find.text('= 2h'), findsOneWidget);
      await tester.enterText(field('How long'), 'soon');
      await tester.pump();
      expect(find.textContaining('= '), findsNothing);
    });

    testWidgets('the quick buttons fill the box', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.tap(find.widgetWithText(ActionChip, '2h'));
      await tester.pump();
      expect(
        tester.widget<TextField>(field('How long')).controller!.text,
        '2h',
      );
      expect(find.text('= 2h'), findsOneWidget);
      await tester.tap(find.widgetWithText(ActionChip, '15m'));
      await tester.pump();
      expect(
        tester.widget<TextField>(field('How long')).controller!.text,
        '15m',
      );
    });

    testWidgets('empty, unclear, zero and over-a-day are explained', (
      tester,
    ) async {
      await openTime(tester);
      await openForm(tester);
      for (final (text, message) in [
        ('', 'Enter how long, like 1h 30m.'),
        ('90', 'Write it with h or m, like 1h 30m or 90 min.'),
        ('0m', 'It must be at least 1 minute.'),
        ('25h', 'A day has only 24 hours.'),
      ]) {
        await tester.enterText(field('How long'), text);
        await tester.pump();
        await save(tester);
        expect(find.text(message), findsOneWidget, reason: '"$text"');
        expect(repo.items.length, 6, reason: 'nothing saved for "$text"');
      }
      expect(find.byType(TimeFormPage), findsOneWidget);
    });

    testWidgets('an error goes away when you type again', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '90');
      await save(tester);
      expect(find.textContaining('Write it with h or m'), findsOneWidget);
      await tester.enterText(field('How long'), '90m');
      await tester.pump();
      expect(find.textContaining('Write it with h or m'), findsNothing);
    });
  });

  group('the log form: saving', () {
    testWidgets('saves category, topic, time, day and note', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '1h 30m');
      await tester.tap(find.text('Coding'));
      await tester.pump();
      await tester.enterText(field('Topic'), '  Drift   migrations ');
      await scrollTo(tester, field('Note'));
      await tester.enterText(field('Note'), 'schema v6');
      await save(tester);
      final saved = repo.items.first;
      expect(saved.minutes, 90);
      expect(saved.categoryId, 'k-coding');
      expect(saved.topic, 'Drift migrations');
      expect(saved.note, 'schema v6');
      expect(saved.day, const CalendarDay(2026, 12, 13));
    });

    testWidgets('the first category is already chosen', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '10m');
      await save(tester);
      expect(repo.items.first.categoryId, 'k-learning');
    });

    testWidgets('it starts on the day being looked at', (tester) async {
      await openTime(tester);
      await tester.tap(find.bySemanticsLabel('Previous day'));
      await settle(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '20m');
      await save(tester);
      expect(repo.items.first.day, const CalendarDay(2026, 12, 12));
    });

    testWidgets('a failed save keeps the form and says so', (tester) async {
      await openTime(tester);
      await openForm(tester);
      repo.failWrites = true;
      await tester.enterText(field('How long'), '1h');
      await save(tester);
      expect(find.text('Could not save. Please try again.'), findsOneWidget);
      expect(find.byType(TimeFormPage), findsOneWidget);
    });

    testWidgets('topics from before are suggested and filtered', (
      tester,
    ) async {
      await openTime(tester);
      await openForm(tester);
      for (final t in ['Kotlin', 'Flutter', 'Code review', 'Book', 'Dart']) {
        expect(find.widgetWithText(ActionChip, t), findsOneWidget);
      }
      await tester.enterText(field('Topic'), 'fl');
      await tester.pump();
      expect(find.widgetWithText(ActionChip, 'Flutter'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Kotlin'), findsNothing);
      await tester.tap(find.widgetWithText(ActionChip, 'Flutter'));
      await tester.pump();
      expect(
        tester.widget<TextField>(field('Topic')).controller!.text,
        'Flutter',
      );
      // The topic just typed is no longer offered back.
      expect(find.widgetWithText(ActionChip, 'Flutter'), findsNothing);
    });

    testWidgets('a topic that is too long is refused', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '1h');
      await tester.enterText(field('Topic'), 'x' * 41);
      await save(tester);
      expect(
        find.text('Use at most 40 characters in the topic.'),
        findsOneWidget,
      );
      expect(repo.items.length, 6);
    });
  });

  group('the same topic on one day', () {
    Future<void> logKotlin(WidgetTester tester, String minutes) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), minutes);
      await tester.enterText(field('Topic'), 'kotlin');
      await save(tester);
    }

    testWidgets('asks, and "Add to it" adds to the existing line', (
      tester,
    ) async {
      await logKotlin(tester, '1h');
      expect(find.text('Same topic on this day'), findsOneWidget);
      expect(find.textContaining('Kotlin (5h) under Learning'), findsOneWidget);
      await tester.tap(find.text('Add to it'));
      await settle(tester);
      final kotlin = repo.items.where((e) => e.topic == 'Kotlin').toList();
      expect(kotlin, hasLength(1));
      expect(kotlin.single.minutes, 360);
      expect(kotlin.single.note, 'Coroutines', reason: 'the note is kept');
      expect(repo.items.length, 6, reason: 'no new line');
      expect(find.byType(TimeTab), findsOneWidget);
    });

    testWidgets('"Keep separate" makes a second line', (tester) async {
      await logKotlin(tester, '1h');
      await tester.tap(find.text('Keep separate'));
      await settle(tester);
      expect(repo.items.where((e) => e.topic == 'kotlin'), hasLength(1));
      expect(repo.items.length, 7);
    });

    testWidgets('"Cancel" saves nothing and stays on the form', (tester) async {
      await logKotlin(tester, '1h');
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(repo.items.length, 6);
      expect(find.byType(TimeFormPage), findsOneWidget);
    });

    testWidgets('another category with the same topic is not asked', (
      tester,
    ) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '1h');
      await tester.tap(find.text('Coding'));
      await tester.pump();
      await tester.enterText(field('Topic'), 'Kotlin');
      await save(tester);
      expect(find.text('Same topic on this day'), findsNothing);
      expect(repo.items.length, 7);
    });

    testWidgets('another day with the same topic is not asked', (tester) async {
      await openTime(tester);
      await tester.tap(find.bySemanticsLabel('Previous day'));
      await settle(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '1h');
      await tester.enterText(field('Topic'), 'Kotlin');
      await save(tester);
      expect(find.text('Same topic on this day'), findsNothing);
      expect(repo.items.length, 7);
    });

    testWidgets('no topic is never "the same"', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.tap(find.text('Office work').last);
      await tester.pump();
      await tester.enterText(field('How long'), '1h');
      await save(tester);
      expect(find.text('Same topic on this day'), findsNothing);
      expect(repo.items.length, 7);
    });

    testWidgets('adding past a day in one line is refused, not wrapped', (
      tester,
    ) async {
      repo = FakeTimeRepository.sample();
      await logKotlin(tester, '20h');
      await tester.tap(find.text('Add to it'));
      await settle(tester);
      // 5h + 20h would be one line of 25h.
      expect(find.text('A day has only 24 hours.'), findsOneWidget);
      expect(repo.items.firstWhere((e) => e.id == 't1').minutes, 300);
    });
  });

  group('more than 24 hours in a day', () {
    testWidgets('warns, and "Go back" saves nothing', (tester) async {
      await openTime(tester); // 11h 30m already
      await openForm(tester);
      await tester.enterText(field('How long'), '13h');
      await tester.enterText(field('Topic'), 'Marathon');
      await save(tester);
      expect(find.text('More than 24 hours'), findsOneWidget);
      expect(find.textContaining('24h 30m'), findsOneWidget);
      await tester.tap(find.text('Go back'));
      await settle(tester);
      expect(repo.items.length, 6);
      expect(find.byType(TimeFormPage), findsOneWidget);
    });

    testWidgets('"Save anyway" saves', (tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.enterText(field('How long'), '13h');
      await tester.enterText(field('Topic'), 'Marathon');
      await save(tester);
      await tester.tap(find.text('Save anyway'));
      await settle(tester);
      expect(repo.items.length, 7);
      expect(find.byType(TimeTab), findsOneWidget);
      expect(find.text('24h 30m'), findsOneWidget);
    });

    testWidgets('exactly 24 hours does not warn', (tester) async {
      await openTime(tester); // 11h 30m + 12h 30m = 24h
      await openForm(tester);
      await tester.enterText(field('How long'), '12h 30m');
      await tester.enterText(field('Topic'), 'Long day');
      await save(tester);
      expect(find.text('More than 24 hours'), findsNothing);
      expect(repo.items.length, 7);
    });
  });

  group('changing and deleting a line', () {
    Future<void> openKotlin(WidgetTester tester) async {
      await openTime(tester);
      await tester.tap(find.text('Kotlin'));
      await settle(tester);
      expect(find.byType(TimeFormPage), findsOneWidget);
    }

    testWidgets('the form shows what is saved', (tester) async {
      await openKotlin(tester);
      expect(find.text('Change entry'), findsOneWidget);
      expect(
        tester.widget<TextField>(field('How long')).controller!.text,
        '5h',
      );
      expect(
        tester.widget<TextField>(field('Topic')).controller!.text,
        'Kotlin',
      );
      expect(
        tester.widget<TextField>(field('Note')).controller!.text,
        'Coroutines',
      );
    });

    testWidgets('a change is saved on the same line', (tester) async {
      await openKotlin(tester);
      await tester.enterText(field('How long'), '6h 15m');
      await save(tester);
      expect(repo.items.length, 6);
      expect(repo.items.firstWhere((e) => e.id == 't1').minutes, 375);
      expect(find.text('6h 15m'), findsWidgets);
    });

    testWidgets('changing a line does not count itself towards 24 hours', (
      tester,
    ) async {
      await openKotlin(tester);
      // 11h 30m today; Kotlin 5h -> 17h is 23h 30m in all: fine.
      await tester.enterText(field('How long'), '17h');
      await save(tester);
      expect(find.text('More than 24 hours'), findsNothing);
      expect(repo.items.firstWhere((e) => e.id == 't1').minutes, 1020);
    });

    testWidgets('changing it to the same topic as another line is not '
        'asked about', (tester) async {
      await openKotlin(tester);
      await tester.enterText(field('Topic'), 'Flutter');
      await save(tester);
      expect(find.text('Same topic on this day'), findsNothing);
    });

    testWidgets('delete asks first, then removes the line', (tester) async {
      await openKotlin(tester);
      await scrollTo(tester, find.text('Delete entry'));
      await tester.tap(find.text('Delete entry'));
      await settle(tester);
      expect(find.text('Delete this entry?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(repo.items.length, 6);
      await tester.tap(find.text('Delete entry'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await settle(tester);
      expect(repo.items.any((e) => e.id == 't1'), isFalse);
      expect(find.byType(TimeTab), findsOneWidget);
      expect(find.text('Kotlin'), findsNothing);
      expect(find.text('6h 30m'), findsOneWidget); // 11h 30m - 5h
    });

    testWidgets('adding has no delete button', (tester) async {
      await openTime(tester);
      await openForm(tester);
      expect(find.text('Delete entry'), findsNothing);
    });
  });

  group('own categories', () {
    Future<void> openNewCategory(WidgetTester tester) async {
      await openTime(tester);
      await openForm(tester);
      await tester.ensureVisible(find.text('New category'));
      await tester.pump();
      await tester.tap(find.text('New category'));
      await settle(tester);
    }

    testWidgets('a new category is added and chosen', (tester) async {
      await openNewCategory(tester);
      await tester.enterText(find.byType(TextField).last, 'Gym');
      await tester.tap(find.widgetWithText(FilledButton, 'Add category'));
      await settle(tester);
      expect(find.text('Gym'), findsOneWidget);
      expect(categories.items.last.name, 'Gym');
      await tester.enterText(field('How long'), '45m');
      await save(tester);
      expect(repo.items.first.categoryId, categories.items.last.id);
    });

    testWidgets('empty and repeated names are explained in the dialog', (
      tester,
    ) async {
      await openNewCategory(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Add category'));
      await settle(tester);
      expect(find.text('Enter a name.'), findsOneWidget);
      // A built-in name counts as taken too, whatever the capitals.
      await tester.enterText(find.byType(TextField).last, ' learning ');
      await tester.tap(find.widgetWithText(FilledButton, 'Add category'));
      await settle(tester);
      expect(
        find.text('You already have a category with this name.'),
        findsOneWidget,
      );
      expect(categories.items.length, 6);
    });
  });
}
