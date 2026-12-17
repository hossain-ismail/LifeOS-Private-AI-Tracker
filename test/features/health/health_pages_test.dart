import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/presentation/health_form_page.dart';
import 'package:lifeos/features/health/presentation/health_tab.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeHealthRepository repo;

  Future<void> openHealth(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
    FakeHealthRepository? health,
  }) async {
    repo = health ?? FakeHealthRepository.sample();
    await openScreen(
      tester,
      AppRoutes.shell,
      phoneLocale: locale,
      health: repo,
    );
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(
          locale.languageCode == 'bn' ? 'স্বাস্থ্য' : 'Health',
        ),
      ),
    );
    await settle(tester);
    expect(find.byType(HealthTab), findsOneWidget);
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

  /// A text box of the form, found by its hint.
  Finder box(String hint) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == hint,
  );

  /// Opens the add form of a kind through the + button and the picker.
  Future<void> addForm(WidgetTester tester, String kind) async {
    await tester.tap(find.bySemanticsLabel('Add health record'));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('option_row')),
        matching: find.text(kind),
      ),
    );
    await settle(tester);
    expect(find.byType(HealthFormPage), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await scrollTo(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
  }

  group('the Health tab', () {
    testWidgets('the newest of each measurement', (tester) async {
      await openHealth(tester);
      expect(find.text('120/80'), findsWidgets);
      expect(find.text('72 bpm'), findsWidgets); // the BP card's pulse
      expect(find.text('72.50 kg'), findsWidgets);
      expect(find.text('BMI 23.67'), findsOneWidget);
      expect(find.text('175 cm'), findsWidgets);
      expect(find.text('68 bpm'), findsWidgets);
      expect(find.text('7h 30m'), findsWidgets);
      expect(find.text('95 mg/dL'), findsWidgets);
      expect(find.text('Fasting'), findsWidgets);
      expect(find.textContaining('Walking'), findsWidgets);
    });

    testWidgets('a walk with no typed calories shows an estimate', (
      tester,
    ) async {
      await openHealth(tester);
      // 3.5 MET x 72.5 kg x 1 h = 254.
      expect(find.text('about 254 kcal (estimated)'), findsWidgets);
    });

    testWidgets('the recent list: by day, newest first', (tester) async {
      await openHealth(tester);
      await scrollTo(tester, find.text('Recent records'));
      expect(find.text('Recent records'), findsOneWidget);
      expect(find.text('Today'), findsWidgets);
      expect(find.text('Yesterday'), findsWidgets);
      // Older records have a date heading.
      await scrollTo(tester, find.text('1 December'));
      expect(find.text('1 December'), findsOneWidget);
    });

    testWidgets('no record yet: dashes, and an invitation', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      expect(find.text('Not recorded yet'), findsNWidgets(7));
      expect(find.text('—'), findsNWidgets(7));
      await scrollTo(tester, find.textContaining('Tap + to add'));
      expect(find.textContaining('Tap + to add'), findsOneWidget);
    });

    testWidgets('it says it gives no medical advice', (tester) async {
      await openHealth(tester);
      await scrollTo(
        tester,
        find.textContaining('does not give medical advice'),
      );
      expect(
        find.textContaining('does not give medical advice'),
        findsOneWidget,
      );
    });

    testWidgets('in Bengali: digits and words', (tester) async {
      await openHealth(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('১২০/৮০'), findsWidgets);
      expect(find.text('৭২.৫০ kg'), findsWidgets);
      expect(find.text('বিএমআই ২৩.৬৭'), findsOneWidget);
      expect(find.text('৭ ঘণ্টা ৩০ মিনিট'), findsWidgets);
      expect(find.text('রক্তচাপ'), findsWidgets);
    });

    testWidgets('a card with data opens that record; an empty one adds', (
      tester,
    ) async {
      await openHealth(tester);
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Blood pressure: 120/80')),
      );
      await settle(tester);
      expect(find.text('Change Blood pressure'), findsOneWidget);
      Get.back<void>();
      await settle(tester);
    });

    testWidgets('an empty card opens the add form for its kind', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Blood sugar: Not recorded')),
      );
      await settle(tester);
      expect(find.text('Add Blood sugar'), findsOneWidget);
    });
  });

  group('the recent list in detail', () {
    testWidgets('days run newest first', (tester) async {
      await openHealth(tester);
      await scrollTo(tester, find.text('1 December'));
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .toList();
      final today = texts.lastIndexOf('Today');
      final yesterday = texts.lastIndexOf('Yesterday');
      final oldest = texts.lastIndexOf('1 December');
      expect(today, lessThan(yesterday));
      expect(yesterday, lessThan(oldest));
    });

    testWidgets('calories the user typed are shown as typed, not estimated', (
      tester,
    ) async {
      final r = FakeHealthRepository([
        ExerciseRecord(
          id: 'e',
          recordedAt: DateTime.utc(2026, 12, 13, 8),
          note: null,
          activity: Activity.running,
          minutes: 30,
          intensity: Intensity.moderate,
          distanceX100: 520,
          caloriesGiven: 310,
        ),
        MetricRecord(
          id: 'w',
          recordedAt: DateTime.utc(2026, 12, 13, 7),
          note: null,
          metric: HealthKind.weight,
          valueX100: 7000,
        ),
      ]);
      await openHealth(tester, health: r);
      expect(find.text('5.20 km · 310 kcal'), findsWidgets);
      expect(find.textContaining('estimated'), findsNothing);
    });
  });

  group('adding', () {
    testWidgets('the picker lists every kind', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await tester.tap(find.bySemanticsLabel('Add health record'));
      await settle(tester);
      for (final k in [
        'Blood pressure',
        'Blood sugar',
        'Weight',
        'Heart rate',
        'Sleep',
        'Exercise',
        'Height',
      ]) {
        expect(
          find.descendant(
            of: find.byKey(const Key('option_row')),
            matching: find.text(k),
          ),
          findsOneWidget,
          reason: k,
        );
      }
    });

    testWidgets('blood pressure is saved as typed, at the time shown', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood pressure');
      await tester.enterText(box('120'), '118');
      await tester.enterText(box('80'), '76');
      await tester.enterText(box('72'), '64');
      await save(tester);
      final r = repo.items.single as BpRecord;
      expect([r.systolic, r.diastolic, r.pulse], [118, 76, 64]);
      // 16:00 in Dhaka is 10:00 UTC.
      expect(r.recordedAt, testNow);
      expect(find.byType(HealthTab), findsOneWidget);
      expect(find.text('118/76'), findsWidgets);
    });

    testWidgets('a pulse is optional', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood pressure');
      await tester.enterText(box('120'), '118');
      await tester.enterText(box('80'), '76');
      await save(tester);
      expect((repo.items.single as BpRecord).pulse, isNull);
    });

    testWidgets('mistakes are explained under the box, nothing is saved', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood pressure');
      await save(tester);
      expect(find.text('Enter a number.'), findsNWidgets(2));
      await tester.enterText(box('120'), '70');
      await tester.enterText(box('80'), '90');
      await save(tester);
      expect(
        find.text('The top number must be bigger than the bottom one.'),
        findsOneWidget,
      );
      await tester.enterText(box('120'), '400');
      await tester.enterText(box('80'), '80');
      await save(tester);
      expect(
        find.text('That does not look right. Please check the number.'),
        findsOneWidget,
      );
      expect(repo.items, isEmpty);
      expect(find.byType(HealthFormPage), findsOneWidget);
    });

    testWidgets('after a mistake, fixing it and saving works', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood pressure');
      await save(tester);
      expect(find.text('Enter a number.'), findsNWidgets(2));
      await tester.enterText(box('120'), '118');
      await tester.enterText(box('80'), '76');
      await save(tester);
      expect(repo.items, hasLength(1));
      expect(find.byType(HealthTab), findsOneWidget);
    });

    testWidgets('an error clears when you type again', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood pressure');
      await save(tester);
      expect(find.text('Enter a number.'), findsNWidgets(2));
      await tester.enterText(box('120'), '1');
      await tester.pump();
      expect(find.text('Enter a number.'), findsOneWidget);
    });

    testWidgets('Bengali digits are read', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood pressure');
      await tester.enterText(box('120'), '১২০');
      await tester.enterText(box('80'), '৮০');
      await save(tester);
      expect((repo.items.single as BpRecord).systolic, 120);
    });

    testWidgets('blood sugar: unit and context are kept with the value', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood sugar');
      await tester.tap(find.text('mmol/L'));
      await tester.tap(find.text('After a meal'));
      await tester.pump();
      await tester.enterText(box('95'), '7.8');
      await save(tester);
      final r = repo.items.single as GlucoseRecord;
      expect(
        [r.valueX100, r.unit, r.context],
        [780, GlucoseUnit.mmol, GlucoseContext.postMeal],
      );
    });

    testWidgets('95 typed in mmol/L is refused (a wrong unit)', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Blood sugar');
      await tester.tap(find.text('mmol/L'));
      await tester.pump();
      await tester.enterText(box('95'), '95');
      await save(tester);
      expect(
        find.text('That does not look right. Please check the number.'),
        findsOneWidget,
      );
      expect(repo.items, isEmpty);
    });

    testWidgets('weight keeps its decimals; heart rate must be whole', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Weight');
      await tester.enterText(box('72.5'), '71.25');
      await save(tester);
      expect((repo.items.single as MetricRecord).valueX100, 7125);

      await addForm(tester, 'Heart rate');
      await tester.enterText(box('72'), '70.5');
      await save(tester);
      expect(find.text('Enter a number.'), findsOneWidget);
      await tester.enterText(box('72'), '70');
      await save(tester);
      expect(repo.items.whereType<MetricRecord>().last.valueX100, 7000);
    });

    testWidgets('sleep: bed the evening before, waking this morning', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Sleep');
      await tester.tap(find.text('4'));
      await tester.pump();
      await save(tester);
      final r = repo.items.single as SleepRecord;
      // Defaults: 23:00 to 07:00 Dhaka = 17:00 to 01:00 UTC.
      expect(r.startAt, DateTime.utc(2026, 12, 12, 17));
      expect(r.endAt, DateTime.utc(2026, 12, 13, 1));
      expect(r.minutes, 480);
      expect(r.quality, 4);
    });

    testWidgets('sleep quality can be left out, or cleared by tapping again', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Sleep');
      await tester.tap(find.text('4'));
      await tester.pump();
      await tester.tap(find.text('4'));
      await tester.pump();
      await save(tester);
      expect((repo.items.single as SleepRecord).quality, isNull);
    });

    testWidgets('exercise: activity, effort, distance and typed calories', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Exercise');
      await tester.tap(find.text('Running'));
      await tester.tap(find.text('Hard'));
      await tester.pump();
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '45 min');
      await tester.enterText(box('5'), '6.5');
      await scrollTo(tester, box('Leave empty and we will estimate'));
      await tester.enterText(box('Leave empty and we will estimate'), '420');
      await save(tester);
      final r = repo.items.single as ExerciseRecord;
      expect(
        [r.activity, r.intensity, r.minutes, r.distanceX100, r.caloriesGiven],
        [Activity.running, Intensity.vigorous, 45, 650, 420],
      );
    });

    testWidgets('exercise: distance and calories can be left out', (
      tester,
    ) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Exercise');
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '1h');
      await save(tester);
      final r = repo.items.single as ExerciseRecord;
      expect([r.distanceX100, r.caloriesGiven], [null, null]);
    });

    testWidgets('exercise: a bad duration is explained', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Exercise');
      await tester.enterText(box('e.g. 1h 30m or 90 min'), '45');
      await save(tester);
      expect(
        find.text('Write it with h or m, like 1h 30m or 90 min.'),
        findsOneWidget,
      );
      expect(repo.items, isEmpty);
    });

    testWidgets('a failed save keeps the form and says so', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Weight');
      repo.failWrites = true;
      await tester.enterText(box('72.5'), '72');
      await save(tester);
      expect(find.text('Could not save. Please try again.'), findsOneWidget);
      expect(find.byType(HealthFormPage), findsOneWidget);
    });

    testWidgets('a note is kept', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Weight');
      await tester.enterText(box('72.5'), '72');
      await scrollTo(tester, box('Optional'));
      await tester.enterText(box('Optional'), '  after run ');
      await save(tester);
      expect((repo.items.single).note, 'after run');
    });
  });

  group('changing and deleting', () {
    testWidgets('the form shows what is saved', (tester) async {
      await openHealth(tester);
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Blood pressure: 120/80')),
      );
      await settle(tester);
      expect(tester.widget<TextField>(box('120')).controller!.text, '120');
      expect(tester.widget<TextField>(box('80')).controller!.text, '80');
      expect(tester.widget<TextField>(box('72')).controller!.text, '72');
    });

    testWidgets('a change is saved on the same record', (tester) async {
      await openHealth(tester);
      final before = repo.items.length;
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Blood pressure: 120/80')),
      );
      await settle(tester);
      await tester.enterText(box('120'), '128');
      await save(tester);
      expect(repo.items.length, before);
      expect(
        (repo.items.firstWhere((r) => r.id == 'bp1') as BpRecord).systolic,
        128,
      );
    });

    testWidgets('delete asks first, then removes the record', (tester) async {
      await openHealth(tester);
      final before = repo.items.length;
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Blood pressure: 120/80')),
      );
      await settle(tester);
      await scrollTo(tester, find.text('Delete record'));
      await tester.tap(find.text('Delete record'));
      await settle(tester);
      expect(find.text('Delete this record?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(repo.items.length, before);
      await tester.tap(find.text('Delete record'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await settle(tester);
      expect(repo.items.length, before - 1);
      expect(find.byType(HealthTab), findsOneWidget);
    });

    testWidgets('adding has no delete button', (tester) async {
      await openHealth(tester, health: FakeHealthRepository());
      await addForm(tester, 'Weight');
      expect(find.text('Delete record'), findsNothing);
    });
  });
}
