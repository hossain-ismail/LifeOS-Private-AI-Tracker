import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';
import 'activity_categories_table.dart';

/// One log line: a category, a topic, minutes, and the day it counts for.
@DataClassName('TimeEntryRow')
@TableIndex(name: 'time_entries_day', columns: {#entryDate})
class TimeEntries extends Table with BaseColumns {
  TextColumn get categoryId => text().references(ActivityCategories, #id)();

  /// What it was about ("Kotlin"). Empty text when the user gave none.
  TextColumn get topic => text().withDefault(const Constant(''))();

  /// Whole minutes, 1 to 1440.
  IntColumn get durationMin => integer()();

  /// The day it counts for, as `YYYY-MM-DD` in the user's calendar. Text in
  /// this form sorts and compares like dates.
  TextColumn get entryDate => text()();

  TextColumn get note => text().nullable()();

  /// Where it came from: "manual" now; the chat assistant later.
  TextColumn get source => text().withDefault(const Constant('manual'))();
}
