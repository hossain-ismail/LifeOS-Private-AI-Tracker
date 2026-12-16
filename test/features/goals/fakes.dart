import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/goals/domain/goal_repository.dart';
import 'package:lifeos/shared/time/user_clock.dart';

/// Goals kept in memory.
class FakeGoalRepository implements GoalRepository {
  FakeGoalRepository([List<Goal>? start]) : _items = [...?start];

  /// Sleep 7h a day, 10h of Learning a week, saving 20,000 a month.
  factory FakeGoalRepository.sample() {
    const today = CalendarDay(2026, 12, 1);
    return FakeGoalRepository([
      const Goal(
        id: 'g1',
        metric: GoalMetric.sleep,
        period: GoalPeriod.daily,
        target: 420,
        categoryId: null,
        currencyCode: null,
        startDay: today,
      ),
      const Goal(
        id: 'g2',
        metric: GoalMetric.timeLogged,
        period: GoalPeriod.weekly,
        target: 600,
        categoryId: 'k-learning',
        currencyCode: null,
        startDay: today,
      ),
      const Goal(
        id: 'g3',
        metric: GoalMetric.saving,
        period: GoalPeriod.monthly,
        target: 2000000,
        categoryId: null,
        currencyCode: 'BDT',
        startDay: today,
      ),
    ]);
  }

  final List<Goal> _items;
  final _changes = StreamController<void>.broadcast();
  bool failWrites = false;

  List<Goal> get items => List.unmodifiable(_items);

  @override
  Stream<List<Goal>> watchAll() async* {
    yield items;
    await for (final _ in _changes.stream) {
      yield items;
    }
  }

  @override
  Future<List<Goal>> getAll() async => items;

  @override
  Future<Goal?> byId(String id) async {
    for (final g in _items) {
      if (g.id == id) return g;
    }
    return null;
  }

  @override
  Future<Goal> add(GoalDraft d) async {
    if (failWrites) throw StateError('database busy');
    final g = Goal(
      id: newId(),
      metric: d.metric,
      period: d.period,
      target: d.target,
      categoryId: d.categoryId,
      currencyCode: d.currencyCode,
      startDay: d.startDay,
    );
    _items.add(g);
    _changes.add(null);
    return g;
  }

  @override
  Future<void> updateTarget(String id, int target) async {
    if (failWrites) throw StateError('database busy');
    final i = _items.indexWhere((g) => g.id == id);
    final g = _items[i];
    _items[i] = Goal(
      id: g.id,
      metric: g.metric,
      period: g.period,
      target: target,
      categoryId: g.categoryId,
      currencyCode: g.currencyCode,
      startDay: g.startDay,
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((g) => g.id == id);
    _changes.add(null);
  }
}
