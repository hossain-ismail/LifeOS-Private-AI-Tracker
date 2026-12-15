import 'meal.dart';

abstract class MealRepository {
  /// Meals from [fromUtc] (included) to [toUtc] (excluded), newest first.
  Stream<List<Meal>> watchRange(DateTime fromUtc, DateTime toUtc);
  Future<Meal?> byId(String id);

  /// Saves a new meal (its id is ignored) and returns it.
  Future<Meal> add(Meal meal);
  Future<void> update(Meal meal);
  Future<void> delete(String id);

  /// Foods the user typed before (not built-in ones), most recent first.
  Stream<List<String>> watchOwnFoods({int limit = 20});
}
