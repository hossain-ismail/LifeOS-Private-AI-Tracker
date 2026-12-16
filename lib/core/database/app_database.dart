import 'package:drift/drift.dart';

import '../../features/documents/data/document_dao.dart';
import '../../features/documents/data/documents_table.dart';
import '../../features/documents/domain/document.dart';
import '../../features/finance/data/account_dao.dart';
import '../../features/settings/data/app_settings_dao.dart';
import '../../features/finance/data/accounts_table.dart';
import '../../features/finance/data/budget_dao.dart';
import '../../features/finance/data/budgets_table.dart';
import '../../features/finance/data/categories_table.dart';
import '../../features/finance/data/category_dao.dart';
import '../../features/finance/data/transaction_dao.dart';
import '../../features/finance/data/transactions_table.dart';
import '../../features/finance/domain/account_type.dart';
import '../../features/finance/domain/budget.dart';
import '../../features/finance/domain/transaction_type.dart';
import '../../features/goals/data/goal_dao.dart';
import '../../features/goals/data/goals_table.dart';
import '../../features/goals/domain/goal.dart';
import '../../features/health/data/health_dao.dart';
import '../../features/health/data/health_tables.dart';
import '../../features/health/data/meal_tables.dart';
import '../../features/health/data/medicine_tables.dart';
import '../../features/health/domain/health_record.dart';
import '../../features/health/domain/meal.dart';
import '../../features/health/domain/medicine.dart';
import '../../features/profile/data/app_module_set_converter.dart';
import '../../features/time/data/activity_categories_table.dart';
import '../../features/time/data/activity_category_dao.dart';
import '../../features/time/data/time_entries_table.dart';
import '../../features/time/data/time_entry_dao.dart';
import '../../features/profile/domain/app_module.dart';
import '../../features/profile/data/user_profile_dao.dart';
import '../../features/profile/data/user_profiles_table.dart';
import 'converters/utc_iso_converter.dart';
import 'tables/app_settings.dart';
import 'tables/base_columns.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppSettings,
    UserProfiles,
    Accounts,
    Categories,
    Transactions,
    TransactionItems,
    Budgets,
    ActivityCategories,
    TimeEntries,
    BpRecords,
    GlucoseRecords,
    HealthMetrics,
    SleepRecords,
    ExerciseRecords,
    Meals,
    MealItems,
    Medicines,
    MedicineLogs,
    Goals,
    Documents,
  ],
  daos: [
    UserProfileDao,
    AccountDao,
    CategoryDao,
    TransactionDao,
    AppSettingsDao,
    BudgetDao,
    ActivityCategoryDao,
    TimeEntryDao,
    HealthDao,
    GoalDao,
    DocumentDao,
  ],
  include: {'../../features/documents/data/document_search.drift'},
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Drift opens the file lazily, on the first query. Call this at startup so
  /// a wrong key or missing encryption fails immediately, not at first use.
  Future<void> ensureOpen() => doWhenOpened((_) {});

  /// Bump this and add a step in [migration] whenever a table changes.
  @override
  int get schemaVersion => 11;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 -> v2 (F02): the user profile. Existing tables are left alone.
      if (from < 2) {
        await m.createTable(userProfiles);
      }
      // v2 -> v3 (F04): accounts and categories.
      if (from < 3) {
        await m.createTable(accounts);
        await m.createTable(categories);
      }
      // v3 -> v4 (F05): transactions and their items, with their indexes.
      if (from < 4) {
        await m.createTable(transactions);
        await m.createTable(transactionItems);
        await m.createIndex(transactionsAccountTime);
        await m.createIndex(transactionsTime);
        await m.createIndex(transactionsGroup);
        await m.createIndex(transactionItemsTx);
      }
      // v4 -> v5 (F06): budgets.
      if (from < 5) {
        await m.createTable(budgets);
        await m.createIndex(budgetsTarget);
      }
      // v5 -> v6 (F08): the time log.
      if (from < 6) {
        await m.createTable(activityCategories);
        await m.createTable(timeEntries);
        await m.createIndex(timeEntriesDay);
      }
      // v6 -> v7 (F10): health records.
      if (from < 7) {
        await m.createTable(bpRecords);
        await m.createTable(glucoseRecords);
        await m.createTable(healthMetrics);
        await m.createTable(sleepRecords);
        await m.createTable(exerciseRecords);
        await m.createIndex(bpRecordsTime);
        await m.createIndex(glucoseRecordsTime);
        await m.createIndex(healthMetricsTime);
        await m.createIndex(sleepRecordsTime);
        await m.createIndex(exerciseRecordsTime);
      }
      // v7 -> v8 (F22, food log): meals and what was in them.
      if (from < 8) {
        await m.createTable(meals);
        await m.createTable(mealItems);
        await m.createIndex(mealsTime);
        await m.createIndex(mealItemsMeal);
      }
      // v8 -> v9 (F11): medicines and the answers for their doses.
      if (from < 9) {
        await m.createTable(medicines);
        await m.createTable(medicineLogs);
        await m.createIndex(medicineLogsDay);
      }
      // v9 -> v10 (F14): goals.
      if (from < 10) {
        await m.createTable(goals);
        await m.createIndex(goalsTarget);
      }
      // v10 -> v11 (F18): documents and their search index.
      if (from < 11) {
        await m.createTable(documents);
        await m.createTable(documentChunks);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
