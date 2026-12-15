import 'meal.dart';
import 'meal_repository.dart';
import 'meal_rules.dart';

class WatchMeals {
  const WatchMeals(this._repository);
  final MealRepository _repository;

  Stream<List<Meal>> call(DateTime fromUtc, DateTime toUtc) =>
      _repository.watchRange(fromUtc, toUtc);
}

class WatchOwnFoods {
  const WatchOwnFoods(this._repository);
  final MealRepository _repository;

  Stream<List<String>> call() => _repository.watchOwnFoods();
}

Meal _tidy(Meal m) {
  // Same food twice in a meal is one; names are tidied.
  final seen = <String>{};
  final items = <MealItem>[];
  for (final i in m.items) {
    final name = MealRules.normalize(i.name);
    final k = i.foodKey ?? 'own:${MealRules.key(name)}';
    if (seen.add(k)) {
      items.add(MealItem(name: name, foodKey: i.foodKey, tags: i.tags));
    }
  }
  final note = m.note?.trim();
  return Meal(
    id: m.id,
    eatenAt: m.eatenAt,
    type: m.type,
    amount: m.amount,
    items: items,
    note: note == null || note.isEmpty ? null : note,
  );
}

class AddMeal {
  const AddMeal(this._repository, this._now);
  final MealRepository _repository;
  final DateTime Function() _now;

  Future<Meal> call(Meal meal) async {
    final problem = MealRules.problem(meal, _now());
    if (problem != null) throw MealException(problem);
    return _repository.add(_tidy(meal));
  }
}

class UpdateMeal {
  const UpdateMeal(this._repository, this._now);
  final MealRepository _repository;
  final DateTime Function() _now;

  Future<void> call(Meal meal) async {
    final problem = MealRules.problem(meal, _now());
    if (problem != null) throw MealException(problem);
    if (await _repository.byId(meal.id) == null) {
      throw const MealException(MealError.notFound);
    }
    await _repository.update(_tidy(meal));
  }
}

class DeleteMeal {
  const DeleteMeal(this._repository);
  final MealRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
