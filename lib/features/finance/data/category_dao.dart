import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'categories_table.dart';

part 'category_dao.g.dart';

/// Database access for categories. It knows rows, not the domain entity.
@DriftAccessor(tables: [Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.attachedDatabase);

  SimpleSelectStatement<$CategoriesTable, CategoryRow> _alive({
    required bool includeArchived,
  }) => select(categories)
    ..where(
      (row) =>
          row.deletedAt.isNull() &
          (includeArchived ? const Constant(true) : row.archived.equals(false)),
    )
    ..orderBy([
      (row) => OrderingTerm.asc(row.sortOrder),
      (row) => OrderingTerm.asc(row.createdAt),
    ]);

  Future<List<CategoryRow>> all({bool includeArchived = true}) =>
      _alive(includeArchived: includeArchived).get();

  Stream<List<CategoryRow>> watchAll({bool includeArchived = true}) =>
      _alive(includeArchived: includeArchived).watch();

  Future<CategoryRow?> byId(String id) =>
      (select(categories)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  Future<int> nextSortOrder() async {
    final maxOrder = categories.sortOrder.max();
    final result = await (selectOnly(
      categories,
    )..addColumns([maxOrder])).map((r) => r.read(maxOrder)).getSingle();
    return (result ?? -1) + 1;
  }

  Future<void> insertRow(CategoriesCompanion row) =>
      into(categories).insert(row);

  Future<void> updateRow(String id, CategoriesCompanion changes) =>
      (update(categories)..where((row) => row.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );
}
