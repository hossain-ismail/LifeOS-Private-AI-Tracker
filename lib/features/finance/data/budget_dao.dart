import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'budgets_table.dart';

part 'budget_dao.g.dart';

/// Database access for budgets. It knows rows, not the domain entity.
@DriftAccessor(tables: [Budgets])
class BudgetDao extends DatabaseAccessor<AppDatabase> with _$BudgetDaoMixin {
  BudgetDao(super.attachedDatabase);

  SimpleSelectStatement<$BudgetsTable, BudgetRow> get _alive => select(budgets)
    ..where((b) => b.deletedAt.isNull())
    ..orderBy([(b) => OrderingTerm.asc(b.createdAt)]);

  Future<List<BudgetRow>> all() => _alive.get();

  Stream<List<BudgetRow>> watchAll() => _alive.watch();

  Future<BudgetRow?> byId(String id) => (select(
    budgets,
  )..where((b) => b.id.equals(id) & b.deletedAt.isNull())).getSingleOrNull();

  Future<void> insertRow(BudgetsCompanion row) => into(budgets).insert(row);

  Future<void> updateRow(String id, BudgetsCompanion changes) =>
      (update(budgets)..where((b) => b.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );

  Future<void> softDelete(String id) =>
      (update(budgets)..where((b) => b.id.equals(id))).write(
        BudgetsCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
}
