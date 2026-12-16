import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../../../shared/time/user_clock.dart';
import '../domain/goal.dart';
import '../domain/goal_repository.dart';
import 'goal_dao.dart';

Goal _goal(GoalRow r) {
  final p = r.startDate.split('-').map(int.parse).toList();
  return Goal(
    id: r.id,
    metric: r.metric,
    period: r.period,
    target: r.targetValue,
    categoryId: r.categoryId,
    currencyCode: r.currencyCode,
    startDay: CalendarDay(p[0], p[1], p[2]),
  );
}

class GoalRepositoryImpl implements GoalRepository {
  GoalRepositoryImpl(this._dao);
  final GoalDao _dao;

  @override
  Stream<List<Goal>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(_goal).toList());

  @override
  Future<List<Goal>> getAll() async => (await _dao.all()).map(_goal).toList();

  @override
  Future<Goal?> byId(String id) async {
    final r = await _dao.byId(id);
    return r == null ? null : _goal(r);
  }

  @override
  Future<Goal> add(GoalDraft d) async {
    final id = newId();
    await _dao.insertRow(
      GoalsCompanion.insert(
        id: Value(id),
        metric: d.metric,
        period: d.period,
        targetValue: d.target,
        categoryId: Value(d.categoryId),
        currencyCode: Value(d.currencyCode),
        startDate: d.startDay.toString(),
      ),
    );
    return (await byId(id))!;
  }

  @override
  Future<void> updateTarget(String id, int target) =>
      _dao.updateRow(id, GoalsCompanion(targetValue: Value(target)));

  @override
  Future<void> delete(String id) => _dao.softDelete(id);
}
