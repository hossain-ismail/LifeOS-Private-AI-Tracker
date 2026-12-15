import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';
import '../domain/budget.dart';
import 'categories_table.dart';

/// Spending limits. One per (category or all spending) and period.
@DataClassName('BudgetRow')
@TableIndex(name: 'budgets_target', columns: {#period, #categoryId})
class Budgets extends Table with BaseColumns {
  /// The category it limits. Empty for a budget on all spending.
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// The limit, a whole number of the currency's smallest unit. Above zero.
  IntColumn get amountMinor => integer()();

  TextColumn get period => textEnum<BudgetPeriod>()();

  /// The currency the limit is in; only spending in it counts.
  TextColumn get currencyCode => text()();

  /// The day it was set, as `YYYY-MM-DD` in the user's calendar.
  TextColumn get startDate => text()();
}
