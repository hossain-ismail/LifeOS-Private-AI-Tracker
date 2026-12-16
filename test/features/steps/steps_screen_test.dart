import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/dashboard/presentation/dashboard_view.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/steps/domain/step_log.dart';
import 'package:lifeos/features/steps/presentation/steps_controller.dart';
import 'package:lifeos/features/steps/presentation/walking_card.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import '../health/fakes.dart';
import 'fakes.dart';

Future<void> settle(WidgetTester tester) async =>
    tester.pumpAndSettle(const Duration(milliseconds: 100));

void main() {
  late FakeStepSource sensor;
  late FakeSettingsRepository settings;
  late FakeHealthRepository health;

  setUp(() {
    sensor = FakeStepSource();
    settings = FakeSettingsRepository();
    health = FakeHealthRepository();
  });
  tearDown(Get.reset);

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(411, 914),
    double textScale = 1,
    Locale locale = const Locale('en', 'GB'),
    Brightness brightness = Brightness.light,
  }) => openScreen(
    tester,
    AppRoutes.shell,
    size: size,
    textScale: textScale,
    phoneLocale: locale,
    brightness: brightness,
    steps: sensor,
    settings: settings,
    health: health,
  );

  Future<void> toHealth(WidgetTester tester, [String tab = 'Health']) async {
    await tester.tap(find.text(tab).last);
    await settle(tester);
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  GlanceCard walking(WidgetTester tester) => tester.widget(
    find.ancestor(of: find.text('Walking'), matching: find.byType(GlanceCard)),
  );

  /// Two sensor readings, then long enough for the delayed save.
  Future<void> walk(WidgetTester tester, int from, int to) async {
    sensor.emit(from);
    sensor.emit(to);
    await tester.pump(StepsController.saveAfter);
    await settle(tester);
  }

  testWidgets('off at first: nothing is asked and nothing is read', (
    tester,
  ) async {
    await open(tester);
    expect(walking(tester).value, 'Not counting');
    expect(walking(tester).fraction, isNull);
    expect(sensor.asked, 0);
    expect(sensor.listened, isFalse);
  });

  testWidgets('automatic: asks, counts, saves and shows on Home', (
    tester,
  ) async {
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Count automatically'));
    expect(sensor.asked, 1);
    expect(sensor.listened, isTrue);
    await walk(tester, 1000, 7240);
    expect(find.text('6,240 steps'), findsOneWidget);
    expect(find.text('1,760 steps to go'), findsOneWidget);
    final saved = StepLog.fromJson(await settings.get(StepsController.key));
    expect(saved.automatic, isTrue);
    expect(saved.days.values.single, 6240);

    await toHealth(tester, 'Home');
    final card = walking(tester);
    expect(card.value, '6,240');
    expect(card.lines, ['Goal 8,000', '1,760 steps to go']);
    expect(card.fraction, closeTo(0.78, 0.001));
    expect(find.textContaining('6,240 steps'), findsOneWidget);
  });

  testWidgets('turning it off stops reading', (tester) async {
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Count automatically'));
    await tapOn(tester, find.text('Count automatically'));
    expect(sensor.listened, isFalse);
  });

  testWidgets('it carries on after the app is opened again', (tester) async {
    await settings.set(
      StepsController.key,
      const StepLog(automatic: true).toJson(),
    );
    await open(tester);
    expect(sensor.listened, isTrue);
    expect(sensor.asked, 0);
  });

  testWidgets('permission taken away later: it says so', (tester) async {
    sensor.isGranted = false;
    await settings.set(
      StepsController.key,
      const StepLog(automatic: true).toJson(),
    );
    await open(tester);
    await toHealth(tester);
    expect(sensor.listened, isFalse);
    expect(find.textContaining('allow physical activity'), findsOneWidget);
  });

  testWidgets('refused: stays off and explains', (tester) async {
    sensor.allow = false;
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Count automatically'));
    expect(sensor.listened, isFalse);
    expect(find.textContaining('allow physical activity'), findsOneWidget);
    await tapOn(tester, find.text('Start walk'));
    expect(find.text('Stop walk'), findsNothing);
  });

  testWidgets('a phone without the sensor', (tester) async {
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Count automatically'));
    sensor.fail();
    await settle(tester);
    expect(find.text('This phone has no step sensor.'), findsOneWidget);
    expect(sensor.listened, isFalse);
    final controller = Get.find<StepsController>();
    expect(controller.log.value.automatic, isFalse);
    final saved = StepLog.fromJson(await settings.get(StepsController.key));
    expect(saved.automatic, isFalse);
    await tapOn(tester, find.text('Start walk'));
    sensor.fail();
    await settle(tester);
    expect(find.text('Stop walk'), findsNothing);
  });

  testWidgets('a walk by hand is recorded as exercise', (tester) async {
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Start walk'));
    await walk(tester, 500, 1700);
    expect(find.textContaining('This walk: 1,200 steps'), findsOneWidget);
    await tapOn(tester, find.text('Stop walk'));
    expect(find.text('Start walk'), findsOneWidget);
    expect(sensor.listened, isFalse, reason: 'automatic is off');
    final record = health.items.single as ExerciseRecord;
    expect(record.activity, Activity.walking);
    expect(record.minutes, 1);
    expect(record.note, '1,200 steps');
  });

  testWidgets('a walk with no steps records nothing', (tester) async {
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Start walk'));
    await tapOn(tester, find.text('Stop walk'));
    expect(health.items, isEmpty);
  });

  testWidgets('the goal can be changed, within limits', (tester) async {
    await open(tester);
    await toHealth(tester);
    await tapOn(tester, find.text('Goal 8,000'));
    await tester.enterText(find.byKey(const Key('step_goal')), '10');
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byKey(const Key('step_goal')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('step_goal')), '5000');
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Goal 5,000'), findsOneWidget);
  });

  testWidgets('a goal outside the limits is never saved', (tester) async {
    await open(tester);
    final controller = Get.find<StepsController>();
    await controller.setGoal(StepLog.minGoal - 1);
    await controller.setGoal(StepLog.maxGoal + 1);
    expect(controller.log.value.goal, StepLog.defaultGoal);
    await controller.setGoal(StepLog.minGoal);
    expect(controller.log.value.goal, StepLog.minGoal);
  });

  for (final size in testScreenSizes.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits $size at $scale, Bengali and dark', (tester) async {
        await open(
          tester,
          size: size,
          textScale: scale,
          locale: const Locale('bn', 'BD'),
          brightness: Brightness.dark,
        );
        final controller = Get.find<StepsController>();
        await controller.setAutomatic(true);
        await controller.startWalk();
        await walk(tester, 0, 99999);
        expect(tester.takeException(), isNull);
        await toHealth(tester, 'স্বাস্থ্য');
        await tester.ensureVisible(find.byType(WalkingCard));
        await settle(tester);
        expect(tester.takeException(), isNull);
        await tester.pump(StepsController.saveAfter);
      });
    }
  }
}
