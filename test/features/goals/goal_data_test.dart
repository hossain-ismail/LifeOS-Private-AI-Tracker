import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/goals/data/goal_repository_impl.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/goals/domain/goal_rules.dart';
import 'package:lifeos/features/goals/domain/goal_use_cases.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13);

void main() {
  late AppDatabase db;
  late GoalRepositoryImpl repo;
  late AddGoal add;
  late ChangeGoalTarget change;
  late DeleteGoal delete;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = GoalRepositoryImpl(db.goalDao);
    add = AddGoal(repo);
    change = ChangeGoalTarget(repo);
    delete = DeleteGoal(repo);
  });
  tearDown(() => db.close());

  GoalDraft draft({
    GoalMetric metric = GoalMetric.timeLogged,
    GoalPeriod period = GoalPeriod.weekly,
    int target = 600,
    String? category,
    String? currency,
  }) => GoalDraft(
    metric: metric,
    period: period,
    target: target,
    startDay: today,
    categoryId: category,
    currencyCode: currency,
  );

  Matcher fails(GoalsError e) =>
      throwsA(isA<GoalsException>().having((x) => x.error, 'e', e));

  test('every kind is saved and read back exactly', () async {
    final a = await add(draft(category: 'c1'));
    final b = await add(
      draft(
        metric: GoalMetric.saving,
        period: GoalPeriod.monthly,
        target: 1000000,
        currency: 'BDT',
      ),
    );
    final c = await add(
      draft(metric: GoalMetric.sleep, period: GoalPeriod.daily, target: 420),
    );
    final d = await add(draft(metric: GoalMetric.exercise, target: 150));
    expect(
      [a.metric, a.period, a.target, a.categoryId, a.currencyCode],
      [GoalMetric.timeLogged, GoalPeriod.weekly, 600, 'c1', null],
    );
    expect(
      [b.metric, b.period, b.target, b.categoryId, b.currencyCode],
      [GoalMetric.saving, GoalPeriod.monthly, 1000000, null, 'BDT'],
    );
    expect(
      [c.metric, c.period, c.target],
      [GoalMetric.sleep, GoalPeriod.daily, 420],
    );
    expect([d.metric, d.target], [GoalMetric.exercise, 150]);
    expect(a.startDay, today);
    expect(a.id, isNotEmpty);
  });

  test('the list is oldest first and updates live', () async {
    final seen = <int>[];
    final sub = repo.watchAll().listen((l) => seen.add(l.length));
    await add(draft(category: 'a'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await add(draft(category: 'b'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await sub.cancel();
    expect(seen.last, 2);
    expect((await repo.getAll()).map((g) => g.categoryId), ['a', 'b']);
  });

  group('rules at saving', () {
    test('refused ones are not stored', () async {
      await expectLater(
        add(draft(target: 0)),
        fails(GoalsError.targetNotPositive),
      );
      await expectLater(
        add(draft(period: GoalPeriod.daily, target: 1441)),
        fails(GoalsError.targetTooLarge),
      );
      await expectLater(
        add(draft(metric: GoalMetric.sleep, category: 'c')),
        fails(GoalsError.categoryNotAllowed),
      );
      await expectLater(
        add(draft(metric: GoalMetric.saving)),
        fails(GoalsError.currencyMissing),
      );
      expect(await db.select(db.goals).get(), isEmpty);
    });

    test('one goal for the same thing in the same period', () async {
      await add(draft(category: 'c1'));
      await expectLater(
        add(draft(category: 'c1', target: 300)),
        fails(GoalsError.exists),
      );
      await add(draft(category: 'c2'));
      await add(draft(category: 'c1', period: GoalPeriod.daily, target: 60));
      await add(draft());
      expect(await repo.getAll(), hasLength(4));
    });

    test('a deleted goal frees its place', () async {
      final g = await add(draft());
      await delete(g.id);
      await add(draft());
      expect(await repo.getAll(), hasLength(1));
    });
  });

  group('changing and deleting', () {
    test('the target changes and nothing else does', () async {
      final g = await add(draft(category: 'c1'));
      await change(g.id, 900);
      final got = (await repo.byId(g.id))!;
      expect(
        [got.target, got.categoryId, got.period, got.metric],
        [900, 'c1', GoalPeriod.weekly, GoalMetric.timeLogged],
      );
    });

    test('the new target follows the same rules', () async {
      final g = await add(draft(period: GoalPeriod.daily, target: 60));
      await expectLater(change(g.id, 0), fails(GoalsError.targetNotPositive));
      await expectLater(change(g.id, 1441), fails(GoalsError.targetTooLarge));
      expect((await repo.byId(g.id))!.target, 60);
    });

    test('a goal that is gone fails clearly', () async {
      final g = await add(draft());
      await delete(g.id);
      await expectLater(change(g.id, 100), fails(GoalsError.notFound));
    });

    test('delete hides it but keeps the row', () async {
      final g = await add(draft());
      await delete(g.id);
      expect(await repo.byId(g.id), isNull);
      expect(await repo.getAll(), isEmpty);
      expect(await db.select(db.goals).get(), hasLength(1));
    });
  });
}
