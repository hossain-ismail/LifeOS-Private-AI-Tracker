import 'goal.dart';

abstract class GoalRepository {
  /// Every goal, oldest first. Deleted ones never appear.
  Stream<List<Goal>> watchAll();
  Future<List<Goal>> getAll();
  Future<Goal?> byId(String id);
  Future<Goal> add(GoalDraft draft);

  /// Changes how much the goal asks for. Nothing else about it changes.
  Future<void> updateTarget(String id, int target);
  Future<void> delete(String id);
}
