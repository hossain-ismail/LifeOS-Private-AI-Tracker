import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/encrypted_database.dart';
import 'package:lifeos/core/database/key/temporary_dev_key_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late Directory dir;
  late File file;
  late String key;
  const wrongKey =
      '0000000000000000000000000000000000000000000000000000000000000000';

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lifeos_db_test');
    file = File('${dir.path}/test.db');
    key = await const TemporaryDevKeyProvider().readKey();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('dev key is 64 hex characters', () {
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(key), isTrue);
  });

  test(
    'database opens, is at the current schema version and stores a row',
    () async {
      final db = AppDatabase(openEncryptedFileDatabase(file, key));
      addTearDown(db.close);

      expect(db.schemaVersion, 2);

      await db
          .into(db.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              settingKey: 'language',
              settingValue: 'bn',
            ),
          );
      final rows = await db.select(db.appSettings).get();
      expect(rows, hasLength(1));
      expect(rows.single.settingValue, 'bn');
    },
  );

  test('base columns: uuid id, UTC timestamps, deletedAt is null', () async {
    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);

    await db
        .into(db.appSettings)
        .insert(
          AppSettingsCompanion.insert(settingKey: 'a', settingValue: '1'),
        );
    final row = await db.select(db.appSettings).getSingle();

    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
        r'[0-9a-f]{12}$',
      ).hasMatch(row.id),
      isTrue,
    );
    expect(row.createdAt.isUtc, isTrue);
    expect(row.updatedAt.isUtc, isTrue);
    expect(row.deletedAt, isNull);

    final raw = await db
        .customSelect('SELECT created_at FROM app_settings')
        .getSingle();
    expect(raw.read<String>('created_at').endsWith('Z'), isTrue);
  });

  test('file on disk is encrypted: no SQLite header, cannot be opened '
      'without the key or with a wrong key', () async {
    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    await db
        .into(db.appSettings)
        .insert(
          AppSettingsCompanion.insert(
            settingKey: 'secret',
            settingValue: 'private-value',
          ),
        );
    await db.close();

    final bytes = await file.readAsBytes();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes), isNot(contains('private-value')));

    final plain = sqlite.sqlite3.open(file.path);
    expect(
      () => plain.select('SELECT count(*) FROM sqlite_master;'),
      throwsA(isA<sqlite.SqliteException>()),
    );
    plain.dispose();

    final wrong = sqlite.sqlite3.open(file.path);
    expect(() {
      applyEncryptionKey(wrong, wrongKey);
    }, throwsA(isA<sqlite.SqliteException>()));
    wrong.dispose();

    final reopened = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(reopened.close);
    final rows = await reopened.select(reopened.appSettings).get();
    expect(rows.single.settingValue, 'private-value');
  });

  test('ensureOpen creates the encrypted file straight away', () async {
    final db = AppDatabase(openEncryptedFileDatabase(file, key));
    addTearDown(db.close);

    expect(file.existsSync(), isFalse, reason: 'opening is lazy');
    await db.ensureOpen();
    expect(file.existsSync(), isTrue);
  });

  test('ensureOpen fails fast when the key is wrong', () async {
    final first = AppDatabase(openEncryptedFileDatabase(file, key));
    await first.ensureOpen();
    await first.close();

    final wrong = AppDatabase(openEncryptedFileDatabase(file, wrongKey));
    addTearDown(wrong.close);
    await expectLater(wrong.ensureOpen(), throwsA(anything));
  });

  test('rejects a key that is not 64 hex characters', () {
    final db = sqlite.sqlite3.openInMemory();
    addTearDown(db.dispose);
    expect(() => applyEncryptionKey(db, 'short'), throwsArgumentError);
  });
}
