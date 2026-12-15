import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../../../shared/time/user_clock.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';
import 'budget_dao.dart';

Budget _entity(BudgetRow row) {
  final parts = row.startDate.split('-').map(int.parse).toList();
  return Budget(
    id: row.id,
    categoryId: row.categoryId,
    amountMinor: row.amountMinor,
    period: row.period,
    currencyCode: row.currencyCode,
    startDay: CalendarDay(parts[0], parts[1], parts[2]),
  );
}

class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl(this._dao);
  final BudgetDao _dao;

  @override
  Stream<List<Budget>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(_entity).toList());

  @override
  Future<List<Budget>> getAll() async =>
      (await _dao.all()).map(_entity).toList();

  @override
  Future<Budget?> byId(String id) async {
    final row = await _dao.byId(id);
    return row == null ? null : _entity(row);
  }

  @override
  Future<Budget> add(BudgetDraft draft) async {
    final id = newId();
    await _dao.insertRow(
      BudgetsCompanion.insert(
        id: Value(id),
        categoryId: Value(draft.categoryId),
        amountMinor: draft.amountMinor,
        period: draft.period,
        currencyCode: draft.currencyCode,
        startDate: draft.startDay.toString(),
      ),
    );
    return (await byId(id))!;
  }

  @override
  Future<void> updateAmount(String id, int amountMinor) =>
      _dao.updateRow(id, BudgetsCompanion(amountMinor: Value(amountMinor)));

  @override
  Future<void> delete(String id) => _dao.softDelete(id);
}
