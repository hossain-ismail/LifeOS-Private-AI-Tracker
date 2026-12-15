import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../../../shared/time/user_clock.dart';
import '../domain/default_activities.dart';
import '../domain/time_entry.dart';
import '../domain/time_repository.dart';
import 'activity_category_dao.dart';
import 'time_entry_dao.dart';

ActivityCategory _category(ActivityCategoryRow row) => ActivityCategory(
  id: row.id,
  systemKey: row.systemKey,
  name: row.name,
  iconKey: row.icon,
  colorValue: row.color,
  archived: row.archived,
  sortOrder: row.sortOrder,
);

CalendarDay _day(String text) {
  final p = text.split('-').map(int.parse).toList();
  return CalendarDay(p[0], p[1], p[2]);
}

TimeEntry _entry(TimeEntryRow row) => TimeEntry(
  id: row.id,
  categoryId: row.categoryId,
  topic: row.topic,
  minutes: row.durationMin,
  day: _day(row.entryDate),
  note: row.note,
);

class TimeRepositoryImpl implements TimeRepository {
  TimeRepositoryImpl(this._dao);
  final TimeEntryDao _dao;

  @override
  Stream<List<TimeEntry>> watchRange(CalendarDay from, CalendarDay to) => _dao
      .watchRange(from.toString(), to.toString())
      .map((rows) => rows.map(_entry).toList());

  @override
  Future<List<TimeEntry>> entriesOn(CalendarDay day) async =>
      (await _dao.range(day.toString(), day.toString())).map(_entry).toList();

  @override
  Future<TimeEntry?> byId(String id) async {
    final row = await _dao.byId(id);
    return row == null ? null : _entry(row);
  }

  @override
  Future<TimeEntry> add(TimeEntryDraft draft) async {
    final id = newId();
    await _dao.insertRow(
      TimeEntriesCompanion.insert(
        id: Value(id),
        categoryId: draft.categoryId,
        topic: Value(draft.topic),
        durationMin: draft.minutes,
        entryDate: draft.day.toString(),
        note: Value(draft.note),
      ),
    );
    return (await byId(id))!;
  }

  @override
  Future<void> update(String id, TimeEntryDraft draft) => _dao.updateRow(
    id,
    TimeEntriesCompanion(
      categoryId: Value(draft.categoryId),
      topic: Value(draft.topic),
      durationMin: Value(draft.minutes),
      entryDate: Value(draft.day.toString()),
      note: Value(draft.note),
    ),
  );

  @override
  Future<void> delete(String id) => _dao.softDelete(id);

  @override
  Stream<List<String>> watchTopics({int limit = 30}) =>
      _dao.watchTopics(limit);
}

/// The setting that remembers the starting categories were added.
const timeSeededSetting = 'time_defaults_seeded';

class ActivityCategoryRepositoryImpl implements ActivityCategoryRepository {
  ActivityCategoryRepositoryImpl(this._db) : _dao = _db.activityCategoryDao;
  final AppDatabase _db;
  final ActivityCategoryDao _dao;

  @override
  Stream<List<ActivityCategory>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(_category).toList());

  @override
  Future<List<ActivityCategory>> getAll() async =>
      (await _dao.all()).map(_category).toList();

  @override
  Future<ActivityCategory?> byId(String id) async {
    final row = await _dao.byId(id);
    return row == null ? null : _category(row);
  }

  @override
  Future<ActivityCategory> add(ActivityCategoryDraft draft) async {
    final order = await _dao.nextSortOrder();
    final id = newId();
    await _dao.insertRow(
      ActivityCategoriesCompanion.insert(
        id: Value(id),
        name: Value(draft.name),
        icon: draft.iconKey,
        color: draft.colorValue,
        sortOrder: Value(order),
      ),
    );
    return (await byId(id))!;
  }

  @override
  Future<bool> seedOnce() {
    // One transaction with the mark, so two calls at once cannot both add.
    return _db.transaction(() async {
      final marked =
          await (_db.select(_db.appSettings)
                ..where((s) => s.settingKey.equals(timeSeededSetting)))
              .getSingleOrNull();
      if (marked != null) return false;
      var order = 0;
      for (final c in DefaultActivities.all) {
        await _db
            .into(_db.activityCategories)
            .insert(
              ActivityCategoriesCompanion.insert(
                systemKey: Value(c.key),
                icon: c.iconKey,
                color: c.colorValue,
                sortOrder: Value(order++),
              ),
            );
      }
      await _db
          .into(_db.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              settingKey: timeSeededSetting,
              settingValue: '1',
            ),
          );
      return true;
    });
  }
}
