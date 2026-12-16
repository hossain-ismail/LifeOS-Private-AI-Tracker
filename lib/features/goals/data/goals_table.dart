import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';
import '../domain/goal.dart';

/// What the user wants to reach each day, week or month.
@DataClassName('GoalRow')
@TableIndex(name: 'goals_target', columns: {#metric, #period})
class Goals extends Table with BaseColumns {
  TextColumn get metric => textEnum<GoalMetric>()();
  TextColumn get period => textEnum<GoalPeriod>()();

  /// Smallest money unit for saving; minutes for everything else. Above zero.
  IntColumn get targetValue => integer()();

  /// Only for a time goal that counts one category.
  TextColumn get categoryId => text().nullable()();

  /// Only for a saving goal.
  TextColumn get currencyCode => text().nullable()();

  /// The day it was set, `YYYY-MM-DD`.
  TextColumn get startDate => text()();
}
