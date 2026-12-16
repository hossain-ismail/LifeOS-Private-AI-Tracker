import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/presentation/medicine_form_page.dart';
import 'package:lifeos/features/health/presentation/medicines_page.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

const today = CalendarDay(2026, 12, 13);

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeMedicineRepository repo;
  late FakeReminderScheduler scheduler;

  /// "Now" in these tests is 16:00 in Dhaka on 13 December: Napa 08:00 is
  /// missed (over three hours ago), Antacid 14:00 is due (two hours ago),
  /// Napa 21:00 is later.
  Future<void> openMedicines(
    WidgetTester tester, {
    FakeMedicineRepository? medicines,
    Locale locale = const Locale('en', 'US'),
  }) async {
    repo = medicines ?? FakeMedicineRepository.sample();
    scheduler = FakeReminderScheduler();
    await openScreen(
      tester,
      AppRoutes.shell,
      phoneLocale: locale,
      medicines: repo,
      reminders: scheduler,
    );
    await settle(tester);
    final bn = locale.languageCode == 'bn';
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(bn ? 'স্বাস্থ্য' : 'Health'),
      ),
    );
    await settle(tester);
    await tester.tap(find.text(bn ? 'ওষুধ' : 'Medicines').first);
    await settle(tester);
    expect(find.byType(MedicinesPage), findsOneWidget);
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
    await tester.tap(find.bySemanticsLabel('Add medicine'));
    await settle(tester);
    expect(find.byType(MedicineFormPage), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await scrollTo(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
  }

  group('today', () {
    testWidgets('every planned dose with its state, earliest first', (
      tester,
    ) async {
      await openMedicines(tester);
      expect(find.text('Napa · 1 tablet'), findsWidgets);
      expect(find.text('8:00 AM'), findsOneWidget);
      expect(find.text('2:00 PM'), findsOneWidget);
      expect(find.text('9:00 PM'), findsOneWidget);
      expect(find.textContaining('After food · Missed'), findsOneWidget);
      expect(
        find.textContaining('Before food · Time to take it'),
        findsOneWidget,
      );
      expect(find.textContaining('After food · Later'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('8:00 AM')).dy,
        lessThan(tester.getTopLeft(find.text('2:00 PM')).dy),
      );
      expect(
        tester.getTopLeft(find.text('2:00 PM')).dy,
        lessThan(tester.getTopLeft(find.text('9:00 PM')).dy),
      );
    });

    testWidgets('Taken turns a dose to taken and offers Undo', (tester) async {
      await openMedicines(tester);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Taken').at(1),
      ); // 14:00
      await settle(tester);
      expect(find.textContaining('Before food · Taken'), findsOneWidget);
      expect(repo.logs.single.status, DoseStatus.taken);
      expect(repo.logs.single.slot, 840);
      expect(find.widgetWithText(TextButton, 'Undo'), findsOneWidget);
    });

    testWidgets('Skip is its own answer', (tester) async {
      await openMedicines(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Skip').at(1));
      await settle(tester);
      expect(find.textContaining('Before food · Skipped'), findsOneWidget);
      expect(repo.logs.single.status, DoseStatus.skipped);
    });

    testWidgets('a missed dose can still be marked taken', (tester) async {
      await openMedicines(tester);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Taken').first,
      ); // 08:00
      await settle(tester);
      expect(find.textContaining('After food · Taken'), findsOneWidget);
      expect(repo.logs.single.slot, 480);
    });

    testWidgets('Undo puts it back to what the clock says', (tester) async {
      await openMedicines(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Taken').first);
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Undo'));
      await settle(tester);
      expect(repo.logs, isEmpty);
      expect(find.textContaining('After food · Missed'), findsOneWidget);
    });

    testWidgets('nothing planned today says so', (tester) async {
      await openMedicines(
        tester,
        medicines: FakeMedicineRepository([
          Medicine(
            id: 'x',
            name: 'Later one',
            dose: '',
            times: const [480],
            food: FoodRelation.any,
            startDay: today.addDays(5),
            endDay: null,
            remind: false,
          ),
        ]),
      );
      expect(find.text('Nothing to take today.'), findsOneWidget);
    });

    testWidgets('no medicines at all: an invitation', (tester) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      expect(find.text('No medicines yet. Tap + to add one.'), findsOneWidget);
      expect(find.text('Last 30 days'), findsNothing);
    });

    testWidgets('in Bengali: words and digits', (tester) async {
      await openMedicines(tester, locale: const Locale('bn', 'BD'));
      expect(find.textContaining('মিস হয়েছে'), findsOneWidget);
      expect(find.textContaining('এখন খাওয়ার সময়'), findsOneWidget);
      expect(find.text('৮:০০ AM'), findsOneWidget);
    });
  });

  group('how regularly', () {
    testWidgets('with no answers every past dose counts as missed', (
      tester,
    ) async {
      await openMedicines(tester);
      // 10 days x (Napa 2 + Antacid 1) before today, plus today's 08:00 =
      // 31 missed; today's 14:00 is due and 21:00 later, so not counted.
      expect(find.text('0% taken'), findsOneWidget);
      expect(find.text('0 taken · 0 skipped · 31 missed'), findsOneWidget);
    });

    testWidgets('answers move the number', (tester) async {
      final logs = [
        for (var d = 1; d <= 10; d++) ...[
          DoseLog(
            id: 'a$d',
            medicineId: 'm1',
            day: today.addDays(-d),
            slot: 480,
            status: DoseStatus.taken,
          ),
          DoseLog(
            id: 'b$d',
            medicineId: 'm1',
            day: today.addDays(-d),
            slot: 1260,
            status: DoseStatus.taken,
          ),
        ],
      ];
      await openMedicines(
        tester,
        medicines: FakeMedicineRepository(
          FakeMedicineRepository.sample().medicines,
          logs,
        ),
      );
      // 20 taken, 10 Antacid missed, today's 08:00 missed: 20 of 31.
      expect(find.text('64% taken'), findsOneWidget);
      expect(find.text('20 taken · 0 skipped · 11 missed'), findsOneWidget);
    });

    testWidgets('only the last 30 days count', (tester) async {
      await openMedicines(
        tester,
        medicines: FakeMedicineRepository([
          Medicine(
            id: 'old',
            name: 'Old',
            dose: '',
            times: const [480],
            food: FoodRelation.any,
            startDay: today.addDays(-100),
            endDay: null,
            remind: false,
          ),
        ]),
      );
      // 29 earlier days + today's 08:00 (missed) = 30.
      expect(find.text('0 taken · 0 skipped · 30 missed'), findsOneWidget);
    });

    testWidgets('a medicine just started has nothing to count yet', (
      tester,
    ) async {
      await openMedicines(
        tester,
        medicines: FakeMedicineRepository([
          Medicine(
            id: 'n',
            name: 'New',
            dose: '',
            times: const [1260],
            food: FoodRelation.any,
            startDay: today,
            endDay: null,
            remind: false,
          ),
        ]),
      );
      expect(find.text('Not enough yet to show.'), findsOneWidget);
    });
  });

  group('the list', () {
    testWidgets('times, food and the last day', (tester) async {
      await openMedicines(tester);
      await scrollTo(tester, find.text('My medicines'));
      expect(find.text('8:00 AM, 9:00 PM · After food'), findsOneWidget);
      expect(
        find.text('2:00 PM · Before food · Until 1 January 2027'),
        findsOneWidget,
      );
    });

    testWidgets('an ended medicine is not listed', (tester) async {
      await openMedicines(
        tester,
        medicines: FakeMedicineRepository([
          Medicine(
            id: 'e',
            name: 'Finished',
            dose: '',
            times: const [480],
            food: FoodRelation.any,
            startDay: today.addDays(-20),
            endDay: today.addDays(-1),
            remind: false,
          ),
          ...FakeMedicineRepository.sample().medicines,
        ]),
      );
      expect(find.text('Finished'), findsNothing);
    });
  });

  group('adding', () {
    testWidgets('name, a preset time and save: reminders are planned', (
      tester,
    ) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      await openForm(tester);
      await tester.enterText(box('Napa'), '  Metformin ');
      await tester.enterText(box('e.g. 1 tablet'), '500 mg');
      await tester.tap(find.textContaining('Morning'));
      await tester.tap(find.textContaining('Night'));
      await tester.pump();
      await tester.tap(find.text('After food'));
      await tester.pump();
      await save(tester);
      final m = repo.medicines.single;
      expect(
        [m.name, m.dose, m.times, m.food],
        [
          'Metformin',
          '500 mg',
          [480, 1260],
          FoodRelation.after,
        ],
      );
      expect(m.startDay, today);
      expect(m.endDay, isNull);
      expect(m.remind, isTrue);
      expect(find.byType(MedicinesPage), findsOneWidget);
      // The phone was asked and the reminders sent.
      expect(scheduler.calls.last.map((r) => r.minutesOfDay), [480, 1260]);
    });

    testWidgets('a number of days sets the last day', (tester) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      await openForm(tester);
      await tester.enterText(box('Napa'), 'Antibiotic');
      await tester.tap(find.textContaining('Noon'));
      await tester.pump();
      await scrollTo(tester, box('e.g. 30, empty means ongoing'));
      await tester.enterText(box('e.g. 30, empty means ongoing'), '7');
      await save(tester);
      expect(repo.medicines.single.endDay, today.addDays(6));
    });

    testWidgets('reminders off: nothing planned and no permission asked', (
      tester,
    ) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      scheduler.allowed = false;
      await openForm(tester);
      await tester.enterText(box('Napa'), 'Vitamin');
      await tester.tap(find.textContaining('Morning'));
      await tester.pump();
      await scrollTo(tester, find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await save(tester);
      expect(repo.medicines.single.remind, isFalse);
      expect(scheduler.asked, 0);
      expect(scheduler.calls.every((c) => c.isEmpty), isTrue);
    });

    testWidgets('permission is asked only when a reminder is wanted', (
      tester,
    ) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      scheduler.allowed = true;
      await openForm(tester);
      await tester.enterText(box('Napa'), 'A');
      await tester.tap(find.textContaining('Morning'));
      await tester.pump();
      await save(tester);
      expect(scheduler.asked, 0, reason: 'already allowed: not asked again');
    });

    testWidgets(
      'when notifications were off and the user allows them, the reminders are sent again',
      (tester) async {
        await openMedicines(tester, medicines: FakeMedicineRepository());
        scheduler
          ..allowed = false
          ..grantWhenAsked = true;
        await openForm(tester);
        await tester.enterText(box('Napa'), 'A');
        await tester.tap(find.textContaining('Morning'));
        await tester.pump();
        await save(tester);
        expect(scheduler.asked, 1);
        // Once when the list changed, and again now that the phone allows it.
        expect(scheduler.calls.where((c) => c.isNotEmpty), hasLength(2));
        expect(find.byType(MedicinesPage), findsOneWidget);
      },
    );

    testWidgets('notifications refused: saved, and the user is told why', (
      tester,
    ) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      scheduler.allowed = false;
      await openForm(tester);
      await tester.enterText(box('Napa'), 'A');
      await tester.tap(find.textContaining('Morning'));
      await tester.pump();
      await save(tester);
      expect(repo.medicines, hasLength(1));
      expect(scheduler.asked, 1);
      expect(
        find.textContaining('Notifications are off for LifeOS'),
        findsOneWidget,
      );
      expect(find.byType(MedicineFormPage), findsOneWidget);
      await save(tester);
      expect(find.byType(MedicinesPage), findsOneWidget);
    });

    testWidgets('an extra time is added and can be removed', (tester) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      await openForm(tester);
      await tester.enterText(box('Napa'), 'A');
      await tester.tap(find.text('Add a time'));
      await settle(tester);
      await tester.tap(find.text('OK'));
      await settle(tester);
      // The picker starts at 12:00.
      expect(find.widgetWithText(InputChip, '12:00 PM'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pump();
      expect(find.widgetWithText(InputChip, '12:00 PM'), findsNothing);
    });

    testWidgets('mistakes are explained, nothing is saved', (tester) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      await openForm(tester);
      await save(tester);
      expect(find.text("Enter the medicine's name."), findsOneWidget);
      await tester.enterText(box('Napa'), 'A');
      await save(tester);
      expect(find.text('Choose at least one time.'), findsOneWidget);
      await tester.tap(find.textContaining('Morning'));
      await tester.pump();
      await scrollTo(tester, box('e.g. 30, empty means ongoing'));
      await tester.enterText(box('e.g. 30, empty means ongoing'), '0');
      await save(tester);
      expect(
        find.text('Enter a whole number of days, 1 or more.'),
        findsOneWidget,
      );
      expect(repo.medicines, isEmpty);
    });

    testWidgets('a failed save keeps the form and says so', (tester) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      await openForm(tester);
      repo.failWrites = true;
      await tester.enterText(box('Napa'), 'A');
      await tester.tap(find.textContaining('Morning'));
      await tester.pump();
      await save(tester);
      expect(find.text('Could not save. Please try again.'), findsOneWidget);
      expect(find.byType(MedicineFormPage), findsOneWidget);
    });
  });

  group('changing and stopping', () {
    Future<void> openNapa(WidgetTester tester) async {
      await openMedicines(tester);
      await scrollTo(tester, find.text('My medicines'));
      await tester.tap(find.text('8:00 AM, 9:00 PM · After food'));
      await settle(tester);
      expect(find.byType(MedicineFormPage), findsOneWidget);
    }

    testWidgets('the form shows what is saved', (tester) async {
      await openNapa(tester);
      expect(find.text('Change medicine'), findsOneWidget);
      expect(tester.widget<TextField>(box('Napa')).controller!.text, 'Napa');
      expect(
        tester.widget<TextField>(box('e.g. 1 tablet')).controller!.text,
        '1 tablet',
      );
      expect(
        find.widgetWithText(FilterChip, 'Morning · 8:00 AM'),
        findsOneWidget,
      );
    });

    testWidgets('a medicine with a last day shows its number of days', (
      tester,
    ) async {
      await openMedicines(tester);
      await scrollTo(tester, find.text('My medicines'));
      await tester.tap(find.textContaining('2:00 PM · Before food'));
      await settle(tester);
      await scrollTo(tester, box('e.g. 30, empty means ongoing'));
      // Started 10 days ago, ends in 19: 30 days in all.
      expect(
        tester
            .widget<TextField>(box('e.g. 30, empty means ongoing'))
            .controller!
            .text,
        '30',
      );
    });

    testWidgets('a new dose changes in place', (tester) async {
      await openNapa(tester);
      await tester.enterText(box('e.g. 1 tablet'), '2 tablets');
      await save(tester);
      expect(repo.medicines, hasLength(2));
      expect(repo.medicines.firstWhere((m) => m.id == 'm1').dose, '2 tablets');
    });

    testWidgets(
      'new times: the old schedule ends yesterday, a new one starts',
      (tester) async {
        await openNapa(tester);
        await tester.tap(find.textContaining('Noon'));
        await tester.pump();
        await save(tester);
        expect(repo.medicines, hasLength(3));
        expect(
          repo.medicines.firstWhere((m) => m.id == 'm1').endDay,
          today.addDays(-1),
        );
        final fresh = repo.medicines.last;
        expect(fresh.times, [480, 840, 1260]);
        expect(fresh.startDay, today);
      },
    );

    testWidgets('stopping asks first', (tester) async {
      await openNapa(tester);
      await scrollTo(tester, find.text('Stop this medicine'));
      await tester.tap(find.text('Stop this medicine'));
      await settle(tester);
      expect(find.text('Stop this medicine?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(repo.medicines.firstWhere((m) => m.id == 'm1').endDay, isNull);
      await tester.tap(find.text('Stop this medicine'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Stop this medicine'));
      await settle(tester);
      expect(
        repo.medicines.firstWhere((m) => m.id == 'm1').endDay,
        today.addDays(-1),
      );
      expect(find.byType(MedicinesPage), findsOneWidget);
      expect(find.text('Napa · 1 tablet'), findsNothing);
    });

    testWidgets('adding has no stop button', (tester) async {
      await openMedicines(tester, medicines: FakeMedicineRepository());
      await openForm(tester);
      expect(find.text('Stop this medicine'), findsNothing);
    });
  });

  group('the Health tab card', () {
    testWidgets('says how many of today\'s doses are taken', (tester) async {
      repo = FakeMedicineRepository.sample();
      scheduler = FakeReminderScheduler();
      await openScreen(
        tester,
        AppRoutes.shell,
        medicines: repo,
        reminders: scheduler,
      );
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('Health'),
        ),
      );
      await settle(tester);
      expect(find.text('0 of 3 taken today'), findsOneWidget);
    });

    testWidgets('a skipped dose is not counted as taken', (tester) async {
      repo = FakeMedicineRepository.sample();
      scheduler = FakeReminderScheduler();
      await openScreen(
        tester,
        AppRoutes.shell,
        medicines: repo,
        reminders: scheduler,
      );
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('Health'),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Medicines').first);
      await settle(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Skip').at(1));
      await settle(tester);
      Get.back<void>();
      await settle(tester);
      expect(find.text('0 of 3 taken today'), findsOneWidget);
      await tester.tap(find.text('Medicines').first);
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Taken').first);
      await settle(tester);
      Get.back<void>();
      await settle(tester);
      expect(find.text('1 of 3 taken today'), findsOneWidget);
    });
  });
}
