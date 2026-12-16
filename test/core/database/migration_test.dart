import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/encrypted_database.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/documents/domain/document.dart';
import 'package:lifeos/features/goals/domain/goal.dart';
import 'package:lifeos/features/health/domain/meal.dart';
import 'package:lifeos/features/health/domain/medicine.dart';

import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v1.dart' as v1;
import '../../generated_migrations/schema_v2.dart' as v2;
import '../../generated_migrations/schema_v3.dart' as v3;
import '../../generated_migrations/schema_v4.dart' as v4;
import '../../generated_migrations/schema_v5.dart' as v5;
import '../../generated_migrations/schema_v6.dart' as v6;
import '../../generated_migrations/schema_v7.dart' as v7;
import '../../generated_migrations/schema_v8.dart' as v8;
import '../../generated_migrations/schema_v10.dart' as v10;
import '../../generated_migrations/schema_v9.dart' as v9;
import '../../support/test_database_key.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test(
    'v1 to the latest version keeps existing data and adds the new tables',
    () async {
      // A phone that already has the app at schema v1, with a saved setting.
      final schema = await verifier.schemaAt(1);
      final oldDb = v1.DatabaseAtV1(schema.newConnection());
      await oldDb.customStatement(
        'INSERT INTO app_settings '
        '(id, created_at, updated_at, setting_key, setting_value) '
        "VALUES ('s1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
        "'language', 'bn')",
      );
      await oldDb.close();

      // The app is updated: open the same file with today's code.
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      // Fails if the upgraded schema differs in any way from the latest
      // snapshot.
      await verifier.migrateAndValidate(db, 11);

      final settings = await db.select(db.appSettings).get();
      expect(settings, hasLength(1), reason: 'old data must survive');
      expect(settings.single.settingKey, 'language');
      expect(settings.single.settingValue, 'bn');

      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.accounts).get(), isEmpty);
      expect(await db.select(db.categories).get(), isEmpty);
    },
  );

  test('v2 to v3 keeps the profile and settings and adds empty finance '
      'tables', () async {
    final schema = await verifier.schemaAt(2);
    final oldDb = v2.DatabaseAtV2(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO app_settings '
      '(id, created_at, updated_at, setting_key, setting_value) '
      "VALUES ('s1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'language', 'bn')",
    );
    await oldDb.customStatement(
      'INSERT INTO user_profile '
      '(id, created_at, updated_at, name, currency_code, timezone_id, '
      'language_code, enabled_modules) '
      "VALUES ('p1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'Rina', 'BDT', 'Asia/Dhaka', 'bn', 'money,health')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect((await db.select(db.appSettings).get()).single.settingValue, 'bn');
    final profile = (await db.select(db.userProfiles).get()).single;
    expect(profile.name, 'Rina');
    expect(profile.currencyCode, 'BDT');
    expect(await db.select(db.accounts).get(), isEmpty);
    expect(await db.select(db.categories).get(), isEmpty);
  });

  test('an ENCRYPTED v2 file upgrades to v3 and keeps its data', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration3');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v2.DatabaseAtV2(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO user_profile '
      '(id, created_at, updated_at, name, currency_code, timezone_id, '
      'language_code, enabled_modules) '
      "VALUES ('p1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'Rina', 'BDT', 'Asia/Dhaka', 'en', 'money')",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect((await db.select(db.userProfiles).get()).single.name, 'Rina');
    expect(await db.select(db.accounts).get(), isEmpty);
    // The new tables really work in the upgraded file.
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            name: 'Cash',
            type: AccountType.cash,
            currencyCode: 'BDT',
          ),
        );
    expect(await db.select(db.accounts).get(), hasLength(1));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test(
    'an ENCRYPTED v1 file upgrades to the latest and keeps its data',
    () async {
      // The real phone has an encrypted file, not an in-memory database.
      final dir = await Directory.systemTemp.createTemp('lifeos_migration');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/lifeos.db');
      final key = randomTestKey();

      final oldDb = v1.DatabaseAtV1(openEncryptedFileDatabase(file, key));
      await oldDb.customStatement(
        'INSERT INTO app_settings '
        '(id, created_at, updated_at, setting_key, setting_value) '
        "VALUES ('s1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
        "'currency', 'BDT')",
      );
      await oldDb.close();

      final db = AppDatabase(openEncryptedFileDatabase(file, key));
      addTearDown(db.close);
      await db.ensureOpen();

      final settings = await db.select(db.appSettings).get();
      expect(settings.single.settingValue, 'BDT');
      expect(await db.select(db.userProfiles).get(), isEmpty);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
    },
  );

  test('v3 to v4 keeps accounts and categories and adds empty transaction '
      'tables with their indexes', () async {
    final schema = await verifier.schemaAt(3);
    final oldDb = v3.DatabaseAtV3(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO accounts '
      '(id, created_at, updated_at, name, type, currency_code, '
      'opening_balance_minor, archived, sort_order) '
      "VALUES ('a1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'Cash', 'cash', 'BDT', 150000, 0, 0)",
    );
    await oldDb.customStatement(
      'INSERT INTO categories '
      '(id, created_at, updated_at, system_key, type, icon, color, archived, '
      'sort_order) '
      "VALUES ('c1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'food', 'expense', 'restaurant', 4290508063, 0, 0)",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    final account = (await db.select(db.accounts).get()).single;
    expect(account.name, 'Cash');
    expect(account.openingBalanceMinor, 150000);
    expect((await db.select(db.categories).get()).single.systemKey, 'food');
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.select(db.transactionItems).get(), isEmpty);

    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name LIKE 'transaction%' ORDER BY name",
        )
        .get();
    expect(indexes.map((r) => r.read<String>('name')), [
      'transaction_items_tx',
      'transactions_account_time',
      'transactions_group',
      'transactions_time',
    ]);
  });

  test('an ENCRYPTED v3 file upgrades to v4, keeps its data and accepts a '
      'transaction', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration4');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v3.DatabaseAtV3(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO accounts '
      '(id, created_at, updated_at, name, type, currency_code, '
      'opening_balance_minor, archived, sort_order) '
      "VALUES ('a1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'bKash', 'mobile', 'BDT', 842000, 0, 0)",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect((await db.select(db.accounts).get()).single.name, 'bKash');
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            accountId: 'a1',
            type: TransactionType.income,
            amountMinor: 5000000,
            occurredAt: DateTime.utc(2026, 12, 13),
          ),
        );
    expect(await db.select(db.transactions).get(), hasLength(1));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('v4 to v5 keeps transactions and adds an empty budgets table', () async {
    final schema = await verifier.schemaAt(4);
    final oldDb = v4.DatabaseAtV4(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO accounts '
      '(id, created_at, updated_at, name, type, currency_code, '
      'opening_balance_minor, archived, sort_order) '
      "VALUES ('a1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'Cash', 'cash', 'BDT', 0, 0, 0)",
    );
    await oldDb.customStatement(
      'INSERT INTO transactions '
      '(id, created_at, updated_at, account_id, type, amount_minor, '
      'occurred_at, source) '
      "VALUES ('t1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'a1', 'income', 5000000, '2026-12-13T10:00:00.000Z', 'manual')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect(
      (await db.select(db.transactions).get()).single.amountMinor,
      5000000,
    );
    expect(await db.select(db.budgets).get(), isEmpty);
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'budgets_target'",
        )
        .get();
    expect(indexes, hasLength(1));
  });

  test('an ENCRYPTED v4 file upgrades to v5 and accepts a budget', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration5');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v4.DatabaseAtV4(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO accounts '
      '(id, created_at, updated_at, name, type, currency_code, '
      'opening_balance_minor, archived, sort_order) '
      "VALUES ('a1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'bKash', 'mobile', 'BDT', 842000, 0, 0)",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect((await db.select(db.accounts).get()).single.name, 'bKash');
    await db
        .into(db.budgets)
        .insert(
          BudgetsCompanion.insert(
            amountMinor: 3000000,
            period: BudgetPeriod.monthly,
            currencyCode: 'BDT',
            startDate: '2026-12-01',
          ),
        );
    expect(await db.select(db.budgets).get(), hasLength(1));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('a fresh install creates the same tables as the v11 snapshot', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureOpen();

    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get();
    expect(tables.map((r) => r.read<String>('name')), [
      'accounts',
      'activity_categories',
      'app_settings',
      'bp_records',
      'budgets',
      'categories',
      'document_chunks',
      'document_chunks_config',
      'document_chunks_content',
      'document_chunks_data',
      'document_chunks_docsize',
      'document_chunks_idx',
      'documents',
      'exercise_records',
      'glucose_records',
      'goals',
      'health_metrics',
      'meal_items',
      'meals',
      'medicine_logs',
      'medicines',
      'sleep_records',
      'time_entries',
      'transaction_items',
      'transactions',
      'user_profile',
    ]);

    final columns = await db
        .customSelect('PRAGMA table_info(user_profile)')
        .get();
    expect(columns.map((r) => r.read<String>('name')), [
      'id',
      'created_at',
      'updated_at',
      'deleted_at',
      'name',
      'currency_code',
      'timezone_id',
      'language_code',
      'enabled_modules',
    ]);
  });

  test(
    'v5 to v6 keeps budgets and adds empty time tables with an index',
    () async {
      final schema = await verifier.schemaAt(5);
      final oldDb = v5.DatabaseAtV5(schema.newConnection());
      await oldDb.customStatement(
        'INSERT INTO budgets '
        '(id, created_at, updated_at, amount_minor, period, currency_code, '
        'start_date) '
        "VALUES ('b1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
        "3000000, 'monthly', 'BDT', '2026-12-01')",
      );
      await oldDb.close();

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 11);

      expect((await db.select(db.budgets).get()).single.amountMinor, 3000000);
      expect(await db.select(db.activityCategories).get(), isEmpty);
      expect(await db.select(db.timeEntries).get(), isEmpty);
      final indexes = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name = 'time_entries_day'",
          )
          .get();
      expect(indexes, hasLength(1));
    },
  );

  test(
    'an ENCRYPTED v5 file upgrades to v6 and accepts a time entry',
    () async {
      final dir = await Directory.systemTemp.createTemp('lifeos_migration6');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/lifeos.db');
      final key = randomTestKey();

      final oldDb = v5.DatabaseAtV5(openEncryptedFileDatabase(file, key));
      await oldDb.customStatement(
        'INSERT INTO accounts '
        '(id, created_at, updated_at, name, type, currency_code, '
        'opening_balance_minor, archived, sort_order) '
        "VALUES ('a1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
        "'bKash', 'mobile', 'BDT', 842000, 0, 0)",
      );
      await oldDb.close();

      final db = AppDatabase(openEncryptedFileDatabase(file, key));
      addTearDown(db.close);
      await db.ensureOpen();

      expect((await db.select(db.accounts).get()).single.name, 'bKash');
      await db
          .into(db.activityCategories)
          .insert(
            ActivityCategoriesCompanion.insert(
              id: const Value('c1'),
              icon: 'school',
              color: 0xFF0F766E,
            ),
          );
      await db
          .into(db.timeEntries)
          .insert(
            TimeEntriesCompanion.insert(
              categoryId: 'c1',
              durationMin: 300,
              entryDate: '2026-12-13',
            ),
          );
      final row = (await db.select(db.timeEntries).get()).single;
      expect(row.durationMin, 300);
      expect(row.topic, '', reason: 'no topic by default');
      expect(row.source, 'manual');
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
    },
  );

  test('v6 to v7 keeps time entries and adds empty health tables', () async {
    final schema = await verifier.schemaAt(6);
    final oldDb = v6.DatabaseAtV6(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO activity_categories '
      '(id, created_at, updated_at, icon, color, archived, sort_order) '
      "VALUES ('c1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'school', 4278190080, 0, 0)",
    );
    await oldDb.customStatement(
      'INSERT INTO time_entries '
      '(id, created_at, updated_at, category_id, topic, duration_min, '
      'entry_date, source) '
      "VALUES ('t1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'c1', 'Kotlin', 300, '2026-12-13', 'manual')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect((await db.select(db.timeEntries).get()).single.durationMin, 300);
    for (final empty in [
      db.select(db.bpRecords).get(),
      db.select(db.glucoseRecords).get(),
      db.select(db.healthMetrics).get(),
      db.select(db.sleepRecords).get(),
      db.select(db.exerciseRecords).get(),
    ]) {
      expect(await empty, isEmpty);
    }
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name LIKE '%\\_time' ESCAPE '\\' "
          "AND name IN ('bp_records_time', 'glucose_records_time', "
          "'health_metrics_time', 'sleep_records_time', "
          "'exercise_records_time')",
        )
        .get();
    expect(indexes, hasLength(5));
  });

  test(
    'an ENCRYPTED v6 file upgrades to v7 and accepts a health record',
    () async {
      final dir = await Directory.systemTemp.createTemp('lifeos_migration7');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/lifeos.db');
      final key = randomTestKey();

      final oldDb = v6.DatabaseAtV6(openEncryptedFileDatabase(file, key));
      await oldDb.customStatement(
        'INSERT INTO accounts '
        '(id, created_at, updated_at, name, type, currency_code, '
        'opening_balance_minor, archived, sort_order) '
        "VALUES ('a1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
        "'bKash', 'mobile', 'BDT', 842000, 0, 0)",
      );
      await oldDb.close();

      final db = AppDatabase(openEncryptedFileDatabase(file, key));
      addTearDown(db.close);
      await db.ensureOpen();

      expect((await db.select(db.accounts).get()).single.name, 'bKash');
      await db
          .into(db.bpRecords)
          .insert(
            BpRecordsCompanion.insert(
              systolic: 120,
              diastolic: 80,
              recordedAt: DateTime.utc(2026, 12, 13, 4),
            ),
          );
      expect((await db.select(db.bpRecords).get()).single.systolic, 120);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
    },
  );

  test('v7 to v8 keeps health records and adds empty meal tables', () async {
    final schema = await verifier.schemaAt(7);
    final oldDb = v7.DatabaseAtV7(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO bp_records '
      '(id, created_at, updated_at, systolic, diastolic, recorded_at, source) '
      "VALUES ('r1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "120, 80, '2026-12-13T04:00:00.000Z', 'manual')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect((await db.select(db.bpRecords).get()).single.systolic, 120);
    expect(await db.select(db.meals).get(), isEmpty);
    expect(await db.select(db.mealItems).get(), isEmpty);
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name IN ('meals_time', 'meal_items_meal')",
        )
        .get();
    expect(indexes, hasLength(2));
  });

  test('an ENCRYPTED v7 file upgrades to v8 and accepts a meal', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration8');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v7.DatabaseAtV7(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO bp_records '
      '(id, created_at, updated_at, systolic, diastolic, recorded_at, source) '
      "VALUES ('r1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "118, 76, '2026-12-13T04:00:00.000Z', 'manual')",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect((await db.select(db.bpRecords).get()).single.systolic, 118);
    await db
        .into(db.meals)
        .insert(
          MealsCompanion.insert(
            id: const Value('m1'),
            eatenAt: DateTime.utc(2026, 12, 13, 6),
            mealType: MealType.lunch,
            amount: MealAmount.normal,
          ),
        );
    await db
        .into(db.mealItems)
        .insert(MealItemsCompanion.insert(mealId: 'm1', name: 'Rice'));
    expect((await db.select(db.mealItems).get()).single.name, 'Rice');
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('v8 to v9 keeps meals and adds empty medicine tables', () async {
    final schema = await verifier.schemaAt(8);
    final oldDb = v8.DatabaseAtV8(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO meals '
      '(id, created_at, updated_at, eaten_at, meal_type, amount, source) '
      "VALUES ('m1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'2026-12-13T06:00:00.000Z', 'lunch', 'normal', 'manual')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect(await db.select(db.meals).get(), hasLength(1));
    expect(await db.select(db.medicines).get(), isEmpty);
    expect(await db.select(db.medicineLogs).get(), isEmpty);
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'medicine_logs_day'",
        )
        .get();
    expect(indexes, hasLength(1));
  });

  test('an ENCRYPTED v8 file upgrades to v9 and accepts a medicine', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration9');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v8.DatabaseAtV8(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO meals '
      '(id, created_at, updated_at, eaten_at, meal_type, amount, source) '
      "VALUES ('m1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'2026-12-13T06:00:00.000Z', 'lunch', 'normal', 'manual')",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect(await db.select(db.meals).get(), hasLength(1));
    await db
        .into(db.medicines)
        .insert(
          MedicinesCompanion.insert(
            name: 'Napa',
            times: '480,1260',
            food: FoodRelation.after,
            startDate: '2026-12-13',
          ),
        );
    final row = (await db.select(db.medicines).get()).single;
    expect(row.times, '480,1260');
    expect(row.remind, isTrue, reason: 'reminders are on by default');
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('v9 to v10 keeps medicines and adds an empty goals table', () async {
    final schema = await verifier.schemaAt(9);
    final oldDb = v9.DatabaseAtV9(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO medicines '
      '(id, created_at, updated_at, name, dose, times, food, start_date, remind) '
      "VALUES ('m1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'Napa', '', '480', 'any', '2026-12-13', 1)",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect((await db.select(db.medicines).get()).single.name, 'Napa');
    expect(await db.select(db.goals).get(), isEmpty);
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'goals_target'",
        )
        .get();
    expect(indexes, hasLength(1));
  });

  test('an ENCRYPTED v9 file upgrades to v10 and accepts a goal', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration10');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v9.DatabaseAtV9(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO medicines '
      '(id, created_at, updated_at, name, dose, times, food, start_date, remind) '
      "VALUES ('m1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'Napa', '', '480', 'any', '2026-12-13', 1)",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect((await db.select(db.medicines).get()).single.name, 'Napa');
    await db
        .into(db.goals)
        .insert(
          GoalsCompanion.insert(
            metric: GoalMetric.sleep,
            period: GoalPeriod.daily,
            targetValue: 420,
            startDate: '2026-12-13',
          ),
        );
    expect((await db.select(db.goals).get()).single.targetValue, 420);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('v10 to v11 keeps goals and adds empty documents and a working search index', () async {
    final schema = await verifier.schemaAt(10);
    final oldDb = v10.DatabaseAtV10(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO goals '
      '(id, created_at, updated_at, metric, period, target_value, start_date) '
      "VALUES ('g1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'sleep', 'daily', 420, '2026-12-13')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 11);

    expect((await db.select(db.goals).get()).single.targetValue, 420);
    expect(await db.select(db.documents).get(), isEmpty);
    await db.documentDao.insertWithChunks(
      DocumentsCompanion.insert(
        id: const Value('d1'),
        title: 'Dr Rahman',
        docType: DocumentType.prescription,
        body: 'Napa 500 twice daily',
      ),
      'd1',
      ['Napa 500 twice daily'],
    );
    expect(await db.documentDao.search('"napa"*', 5), hasLength(1));
  });

  test('an ENCRYPTED v10 file upgrades to v11 and searches Bangla text', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos_migration11');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = randomTestKey();

    final oldDb = v10.DatabaseAtV10(openEncryptedFileDatabase(file, key));
    await oldDb.customStatement(
      'INSERT INTO goals '
      '(id, created_at, updated_at, metric, period, target_value, start_date) '
      "VALUES ('g1', '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', "
      "'sleep', 'daily', 420, '2026-12-13')",
    );
    await oldDb.close();

    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);
    await db.ensureOpen();

    expect((await db.select(db.goals).get()).single.targetValue, 420);
    await db.documentDao.insertWithChunks(
      DocumentsCompanion.insert(
        id: const Value('d1'),
        title: 'রিপোর্ট',
        docType: DocumentType.report,
        body: 'রক্তচাপ ১৩০/৮৫ প্রতিদিন ওষুধ খাবেন',
      ),
      'd1',
      ['রক্তচাপ ১৩০/৮৫ প্রতিদিন ওষুধ খাবেন'],
    );
    expect(await db.documentDao.search('"রক্তচাপ"*', 5), hasLength(1));
    expect(await db.documentDao.search('"ওষুধ"*', 5), hasLength(1));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('the current schema version is 11', () {
    expect(AppDatabase(NativeDatabase.memory()).schemaVersion, 11);
  });
}
