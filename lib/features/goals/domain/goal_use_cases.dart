import 'goal.dart';
import 'goal_repository.dart';
import 'goal_rules.dart';

class WatchGoals {
  const WatchGoals(this._repository);
  final GoalRepository _repository;

  Stream<List<Goal>> call() => _repository.watchAll();
}

class AddGoal {
  const AddGoal(this._repository);
  final GoalRepository _repository;

  /// Throws [GoalsException] when the goal is not acceptable or the same
  /// thing already has a goal for that period.
  Future<Goal> call(GoalDraft draft) async {
    final problem = GoalRules.problem(draft);
    if (problem != null) throw GoalsException(problem);
    final existing = await _repository.getAll();
    if (existing.any((g) => GoalRules.sameTarget(g, draft))) {
      throw const GoalsException(GoalsError.exists);
    }
    return _repository.add(draft);
  }
}

class ChangeGoalTarget {
  const ChangeGoalTarget(this._repository);
  final GoalRepository _repository;

  Future<void> call(String id, int target) async {
    final goal = await _repository.byId(id);
    if (goal == null) throw const GoalsException(GoalsError.notFound);
    final problem = GoalRules.problem(
      GoalDraft(
        metric: goal.metric,
        period: goal.period,
        target: target,
        startDay: goal.startDay,
        categoryId: goal.categoryId,
        currencyCode: goal.currencyCode,
      ),
    );
    if (problem != null) throw GoalsException(problem);
    await _repository.updateTarget(id, target);
  }
}

class DeleteGoal {
  const DeleteGoal(this._repository);
  final GoalRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
