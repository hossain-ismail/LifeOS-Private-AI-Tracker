import 'budget.dart';

abstract class BudgetRepository {
  /// All budgets, oldest first. Deleted ones never appear.
  Stream<List<Budget>> watchAll();
  Future<List<Budget>> getAll();
  Future<Budget?> byId(String id);
  Future<Budget> add(BudgetDraft draft);

  /// Changes the limit. Nothing else about a budget changes.
  Future<void> updateAmount(String id, int amountMinor);

  Future<void> delete(String id);
}
