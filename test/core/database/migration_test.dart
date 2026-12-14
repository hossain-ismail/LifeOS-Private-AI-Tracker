import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/encrypted_database.dart';
import 'package:lifeos/core/database/key/temporary_dev_key_provider.dart';

import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v1.dart' as v1;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test(
    'v1 to v2 keeps existing data and adds the empty profile table',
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

      // Fails if the upgraded schema differs in any way from the v2 snapshot.
      await verifier.migrateAndValidate(db, 2);

      final settings = await db.select(db.appSettings).get();
      expect(settings, hasLength(1), reason: 'old data must survive');
      expect(settings.single.settingKey, 'language');
      expect(settings.single.settingValue, 'bn');

      expect(await db.select(db.userProfiles).get(), isEmpty);
    },
  );

  test('an ENCRYPTED v1 file upgrades to v2 and keeps its data', () async {
    // The real phone has an encrypted file, not an in-memory database.
    final dir = await Directory.systemTemp.createTemp('lifeos_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifeos.db');
    final key = await const TemporaryDevKeyProvider().readKey();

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
    expect(version.read<int>('user_version'), 2);
  });

  test('a fresh install creates the same tables as the v2 snapshot', () async {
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
      'app_settings',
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

  test('the current schema version is 2', () {
    expect(AppDatabase(NativeDatabase.memory()).schemaVersion, 2);
  });
}
