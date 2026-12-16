import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/features/finance/presentation/user_context.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/goals/domain/goal_use_cases.dart';
import 'package:lifeos/features/goals/presentation/goal_form_controller.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../profile/fakes.dart';
import 'fakes.dart';

const goal = Goal(
  id: 'g1',
  metric: GoalMetric.sleep,
  period: GoalPeriod.daily,
  target: 420,
  categoryId: null,
  currencyCode: null,
  startDay: CalendarDay(2026, 12, 1),
);

void main() {
  setUp(() {
    Get.addTranslations(AppTranslations().keys);
    Get.updateLocale(const Locale('en', 'US'));
  });
  tearDown(Get.reset);

  GoalFormController make(FakeGoalRepository repo, {Goal? editing}) {
    final context = UserContext(
      profile: Stream.value(UserProfile.defaults()),
      weekStart: Stream.value(WeekStart.defaultDay),
      zones: FakeTimezones(),
      now: () => DateTime.utc(2026, 12, 13, 10),
    )..onInit();
    return GoalFormController(
      addGoal: AddGoal(repo),
      changeTarget: ChangeGoalTarget(repo),
      deleteGoal: DeleteGoal(repo),
      context: context,
      availableMetrics: GoalMetric.values,
      editing: editing,
      onDone: () {},
    )..onInit();
  }

  test('a goal being changed keeps its kind and period', () {
    final c = make(FakeGoalRepository([goal]), editing: goal);
    c.setMetric(GoalMetric.saving);
    c.setPeriod(GoalPeriod.monthly);
    c.setCategory('x');
    expect(c.metric.value, GoalMetric.sleep);
    expect(c.period.value, GoalPeriod.daily);
    expect(c.categoryId.value, isNull);
  });

  test('a new goal can be anything, and leaving time clears the category', () {
    final c = make(FakeGoalRepository());
    c.setMetric(GoalMetric.timeLogged);
    c.setCategory('c1');
    expect(c.categoryId.value, 'c1');
    c.setMetric(GoalMetric.exercise);
    expect(c.categoryId.value, isNull);
    c.setPeriod(GoalPeriod.monthly);
    expect(c.period.value, GoalPeriod.monthly);
  });

  test('the target box shows a duration in words and money in digits', () {
    expect(
      make(FakeGoalRepository([goal]), editing: goal).targetField.text,
      '7h',
    );
    const money = Goal(
      id: 'm',
      metric: GoalMetric.saving,
      period: GoalPeriod.monthly,
      target: 2000050,
      categoryId: null,
      currencyCode: 'BDT',
      startDay: CalendarDay(2026, 12, 1),
    );
    expect(
      make(FakeGoalRepository([money]), editing: money).targetField.text,
      '20000.50',
    );
  });

  test('changing the target saves it and refuses the same mistakes', () async {
    final repo = FakeGoalRepository([goal]);
    final c = make(repo, editing: goal);
    c.targetField.text = '25h';
    await c.save();
    expect(c.errors['target'], isNotNull);
    expect(repo.items.single.target, 420);
    c.targetField.text = '8h';
    await c.save();
    expect(repo.items.single.target, 480);
  });
}
