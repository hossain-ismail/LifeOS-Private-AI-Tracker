import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'goals_table.dart';

part 'goal_dao.g.dart';

@DriftAccessor(tables: [Goals])
class GoalDao extends DatabaseAccessor<AppDatabase> with _$GoalDaoMixin {
  GoalDao(super.attachedDatabase);

  SimpleSelectStatement<$GoalsTable, GoalRow> get _alive => select(goals)
    ..where((g) => g.deletedAt.isNull())
    ..orderBy([
      (g) => OrderingTerm.asc(g.createdAt),
      (g) => OrderingTerm.asc(g.id),
    ]);

  Future<List<GoalRow>> all() => _alive.get();
  Stream<List<GoalRow>> watchAll() => _alive.watch();

  Future<GoalRow?> byId(String id) => (select(
    goals,
  )..where((g) => g.id.equals(id) & g.deletedAt.isNull())).getSingleOrNull();

  Future<void> insertRow(GoalsCompanion row) => into(goals).insert(row);

  Future<void> updateRow(String id, GoalsCompanion changes) =>
      (update(goals)..where((g) => g.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );

  Future<void> softDelete(String id) =>
      (update(goals)..where((g) => g.id.equals(id))).write(
        GoalsCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
}
