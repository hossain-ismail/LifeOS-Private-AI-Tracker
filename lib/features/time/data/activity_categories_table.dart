import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';

/// What time was spent on (Learning, Coding...).
@DataClassName('ActivityCategoryRow')
class ActivityCategories extends Table with BaseColumns {
  /// Fixed name of a built-in one ("learning"); the words shown come from the
  /// translations. Null for the user's own.
  TextColumn get systemKey => text().nullable()();

  /// The name of one the user made.
  TextColumn get name => text().nullable()();

  TextColumn get icon => text()();

  /// ARGB colour as a whole number.
  IntColumn get color => integer()();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
