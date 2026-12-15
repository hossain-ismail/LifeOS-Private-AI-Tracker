// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_category_dao.dart';

// ignore_for_file: type=lint
mixin _$ActivityCategoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $ActivityCategoriesTable get activityCategories =>
      attachedDatabase.activityCategories;
  ActivityCategoryDaoManager get managers => ActivityCategoryDaoManager(this);
}

class ActivityCategoryDaoManager {
  final _$ActivityCategoryDaoMixin _db;
  ActivityCategoryDaoManager(this._db);
  $$ActivityCategoriesTableTableManager get activityCategories =>
      $$ActivityCategoriesTableTableManager(
        _db.attachedDatabase,
        _db.activityCategories,
      );
}
