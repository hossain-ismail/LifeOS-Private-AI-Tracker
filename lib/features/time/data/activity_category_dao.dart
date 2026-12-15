import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'activity_categories_table.dart';

part 'activity_category_dao.g.dart';

@DriftAccessor(tables: [ActivityCategories])
class ActivityCategoryDao extends DatabaseAccessor<AppDatabase>
    with _$ActivityCategoryDaoMixin {
  ActivityCategoryDao(super.attachedDatabase);

  SimpleSelectStatement<$ActivityCategoriesTable, ActivityCategoryRow>
  get _alive => select(activityCategories)
    ..where((c) => c.deletedAt.isNull())
    ..orderBy([
      (c) => OrderingTerm.asc(c.sortOrder),
      (c) => OrderingTerm.asc(c.createdAt),
    ]);

  Future<List<ActivityCategoryRow>> all() => _alive.get();
  Stream<List<ActivityCategoryRow>> watchAll() => _alive.watch();

  Future<ActivityCategoryRow?> byId(String id) =>
      (select(activityCategories)
            ..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
          .getSingleOrNull();

  Future<int> nextSortOrder() async {
    final maxOrder = activityCategories.sortOrder.max();
    final result = await (selectOnly(
      activityCategories,
    )..addColumns([maxOrder])).map((r) => r.read(maxOrder)).getSingle();
    return (result ?? -1) + 1;
  }

  Future<void> insertRow(ActivityCategoriesCompanion row) =>
      into(activityCategories).insert(row);
}
