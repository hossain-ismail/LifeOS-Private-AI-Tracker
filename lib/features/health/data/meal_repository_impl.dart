import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/converters/utc_iso_converter.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/meal.dart';
import '../domain/meal_repository.dart';

String _tagsText(Set<FoodTag> tags) =>
    (tags.map((t) => t.name).toList()..sort()).join(',');

Set<FoodTag> _tagsOf(String text) => {
  for (final part in text.split(','))
    for (final t in FoodTag.values)
      if (t.name == part) t,
};

class MealRepositoryImpl implements MealRepository {
  MealRepositoryImpl(this._db);
  final AppDatabase _db;

  static const _time = UtcIsoConverter();

  Meal _meal(MealRow row, List<MealItemRow> items) => Meal(
    id: row.id,
    eatenAt: row.eatenAt,
    type: row.mealType,
    amount: row.amount,
    note: row.note,
    items: [
      for (final i in items)
        MealItem(name: i.name, foodKey: i.foodKey, tags: _tagsOf(i.tags)),
    ],
  );

  Future<List<MealItemRow>> _itemsOf(String mealId) =>
      (_db.select(_db.mealItems)
            ..where((i) => i.mealId.equals(mealId) & i.deletedAt.isNull())
            ..orderBy([(i) => OrderingTerm.asc(i.sortOrder)]))
          .get();

  @override
  Stream<List<Meal>> watchRange(DateTime fromUtc, DateTime toUtc) {
    // The meals and their items in one query, so a change to either updates.
    final query =
        _db.select(_db.meals).join([
            leftOuterJoin(
              _db.mealItems,
              _db.mealItems.mealId.equalsExp(_db.meals.id) &
                  _db.mealItems.deletedAt.isNull(),
            ),
          ])
          ..where(
            _db.meals.deletedAt.isNull() &
                _db.meals.eatenAt.isBiggerOrEqualValue(_time.toSql(fromUtc)) &
                _db.meals.eatenAt.isSmallerThanValue(_time.toSql(toUtc)),
          )
          ..orderBy([
            OrderingTerm.desc(_db.meals.eatenAt),
            OrderingTerm.asc(_db.meals.id),
            OrderingTerm.asc(_db.mealItems.sortOrder),
          ]);
    return query.watch().map((rows) {
      final order = <String>[];
      final meals = <String, MealRow>{};
      final items = <String, List<MealItemRow>>{};
      for (final r in rows) {
        final m = r.readTable(_db.meals);
        if (!meals.containsKey(m.id)) {
          meals[m.id] = m;
          items[m.id] = [];
          order.add(m.id);
        }
        final i = r.readTableOrNull(_db.mealItems);
        if (i != null) items[m.id]!.add(i);
      }
      return [for (final id in order) _meal(meals[id]!, items[id]!)];
    });
  }

  @override
  Future<Meal?> byId(String id) async {
    final row = await (_db.select(
      _db.meals,
    )..where((m) => m.id.equals(id) & m.deletedAt.isNull())).getSingleOrNull();
    return row == null ? null : _meal(row, await _itemsOf(id));
  }

  Future<void> _insertItems(String mealId, List<MealItem> items) async {
    for (var i = 0; i < items.length; i++) {
      await _db
          .into(_db.mealItems)
          .insert(
            MealItemsCompanion.insert(
              mealId: mealId,
              name: items[i].name,
              foodKey: Value(items[i].foodKey),
              tags: Value(_tagsText(items[i].tags)),
              sortOrder: Value(i),
            ),
          );
    }
  }

  @override
  Future<Meal> add(Meal meal) async {
    final id = newId();
    await _db.transaction(() async {
      await _db
          .into(_db.meals)
          .insert(
            MealsCompanion.insert(
              id: Value(id),
              eatenAt: meal.eatenAt,
              mealType: meal.type,
              amount: meal.amount,
              note: Value(meal.note),
            ),
          );
      await _insertItems(id, meal.items);
    });
    return (await byId(id))!;
  }

  DateTime get _now => DateTime.now().toUtc();

  @override
  Future<void> update(Meal meal) => _db.transaction(() async {
    await (_db.update(_db.meals)..where((m) => m.id.equals(meal.id))).write(
      MealsCompanion(
        eatenAt: Value(meal.eatenAt),
        mealType: Value(meal.type),
        amount: Value(meal.amount),
        note: Value(meal.note),
        updatedAt: Value(_now),
      ),
    );
    // The items are replaced as a whole: the old rows are marked deleted and
    // the new list added.
    await (_db.update(
      _db.mealItems,
    )..where((i) => i.mealId.equals(meal.id) & i.deletedAt.isNull())).write(
      MealItemsCompanion(deletedAt: Value(_now), updatedAt: Value(_now)),
    );
    await _insertItems(meal.id, meal.items);
  });

  @override
  Future<void> delete(String id) => _db.transaction(() async {
    await (_db.update(_db.meals)..where((m) => m.id.equals(id))).write(
      MealsCompanion(deletedAt: Value(_now), updatedAt: Value(_now)),
    );
    await (_db.update(
      _db.mealItems,
    )..where((i) => i.mealId.equals(id) & i.deletedAt.isNull())).write(
      MealItemsCompanion(deletedAt: Value(_now), updatedAt: Value(_now)),
    );
  });

  @override
  Stream<List<String>> watchOwnFoods({int limit = 20}) => _db
      .customSelect(
        // Foods typed by the user (no built-in key), newest first, each once.
        'SELECT i.name AS name, MAX(i.created_at) AS last '
        'FROM meal_items i JOIN meals m ON m.id = i.meal_id '
        'WHERE i.deleted_at IS NULL AND m.deleted_at IS NULL '
        'AND i.food_key IS NULL '
        'GROUP BY LOWER(i.name) ORDER BY last DESC LIMIT ?',
        variables: [Variable<int>(limit)],
        readsFrom: {_db.mealItems, _db.meals},
      )
      .watch()
      .map((rows) => [for (final r in rows) r.read<String>('name')]);
}
