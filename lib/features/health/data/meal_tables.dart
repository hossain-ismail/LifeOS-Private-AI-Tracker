import 'package:drift/drift.dart';

import '../../../core/database/converters/utc_iso_converter.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/meal.dart';

/// A meal or snack.
@DataClassName('MealRow')
@TableIndex(name: 'meals_time', columns: {#eatenAt})
class Meals extends Table with BaseColumns {
  TextColumn get eatenAt => text().map(const UtcIsoConverter())();
  TextColumn get mealType => textEnum<MealType>()();
  TextColumn get amount => textEnum<MealAmount>()();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}

/// What was in a meal. The tags are kept with the item, comma separated, as
/// they were when it was logged.
@DataClassName('MealItemRow')
@TableIndex(name: 'meal_items_meal', columns: {#mealId})
class MealItems extends Table with BaseColumns {
  TextColumn get mealId => text().references(Meals, #id)();
  TextColumn get name => text()();
  TextColumn get foodKey => text().nullable()();
  TextColumn get tags => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
