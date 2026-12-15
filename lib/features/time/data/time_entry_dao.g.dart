// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'time_entry_dao.dart';

// ignore_for_file: type=lint
mixin _$TimeEntryDaoMixin on DatabaseAccessor<AppDatabase> {
  $ActivityCategoriesTable get activityCategories =>
      attachedDatabase.activityCategories;
  $TimeEntriesTable get timeEntries => attachedDatabase.timeEntries;
  TimeEntryDaoManager get managers => TimeEntryDaoManager(this);
}

class TimeEntryDaoManager {
  final _$TimeEntryDaoMixin _db;
  TimeEntryDaoManager(this._db);
  $$ActivityCategoriesTableTableManager get activityCategories =>
      $$ActivityCategoriesTableTableManager(
        _db.attachedDatabase,
        _db.activityCategories,
      );
  $$TimeEntriesTableTableManager get timeEntries =>
      $$TimeEntriesTableTableManager(_db.attachedDatabase, _db.timeEntries);
}
