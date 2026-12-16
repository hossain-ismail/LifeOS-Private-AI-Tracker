import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/backup/data/backup_store_impl.dart';
import 'package:lifeos/features/backup/domain/backup_codec.dart';
import 'package:lifeos/features/backup/domain/backup_service.dart';

const at = "'2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z'";

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase from;
  late AppDatabase to;

  Future<void> run(AppDatabase db, String sql) => db.customStatement(sql);

  Future<List<Object?>> column(AppDatabase db, String sql) async => [
    for (final row in await db.customSelect(sql).get()) row.data.values.first,
  ];

  Future<void> setting(AppDatabase db, String key, String value) => run(
    db,
    'INSERT INTO app_settings (id, created_at, updated_at, setting_key, '
    "setting_value) VALUES ('s-$key', $at, '$key', '$value')",
  );

  Future<Map<String, String>> settings(AppDatabase db) async => {
    for (final row
        in await db
            .customSelect('SELECT setting_key, setting_value FROM app_settings')
            .get())
      row.data['setting_key'] as String: row.data['setting_value'] as String,
  };

  Future<void> account(AppDatabase db, String id) => run(
    db,
    'INSERT INTO accounts (id, created_at, updated_at, name, type, '
    "currency_code, opening_balance_minor) VALUES ('$id', $at, 'বিকাশ $id', "
    "'cash', 'BDT', -150)",
  );

  Future<void> transfer(BackupStoreImpl a, BackupStoreImpl b) async {
    final dumped = jsonDecode(jsonEncode(await a.dump()));
    await b.restore(dumped as Map<String, Object?>);
  }

  setUp(() async {
    from = AppDatabase(NativeDatabase.memory());
    to = AppDatabase(NativeDatabase.memory());
    await from.ensureOpen();
    await to.ensureOpen();
    await account(from, 'a1');
    await run(
      from,
      'INSERT INTO transactions (id, created_at, updated_at, account_id, '
      "type, amount_minor, occurred_at, note) VALUES ('t1', $at, 'a1', "
      "'expense', 50049, '2026-12-01T00:00:00.000Z', 'চা')",
    );
    await run(
      from,
      'INSERT INTO transaction_items (id, created_at, updated_at, '
      "transaction_id, name, amount_minor) VALUES ('i1', $at, 't1', 'egg', 45)",
    );
    await run(
      from,
      'INSERT INTO documents (id, title, doc_type, body, created_at, '
      "updated_at) VALUES ('d1', 'Rx', 'note', 'napa daily', $at)",
    );
    await run(
      from,
      'INSERT INTO document_chunks (document_id, position, content) VALUES '
      "('d1', 0, 'napa daily')",
    );
  });

  tearDown(() async {
    await from.close();
    await to.close();
  });

  test('every record arrives, links and search included', () async {
    await transfer(BackupStoreImpl(from), BackupStoreImpl(to));
    expect(await column(to, 'SELECT name FROM accounts'), ['বিকাশ a1']);
    expect(await column(to, 'SELECT amount_minor FROM transactions'), [50049]);
    expect(await column(to, 'SELECT name FROM transaction_items'), ['egg']);
    expect(
      await column(
        to,
        'SELECT document_id FROM document_chunks WHERE '
        "document_chunks MATCH 'napa'",
      ),
      ['d1'],
    );
  });

  test('what was on the phone is replaced, not mixed in', () async {
    await account(to, 'old');
    // Something that points at the account being removed.
    await run(
      to,
      'INSERT INTO transactions (id, created_at, updated_at, account_id, '
      "type, amount_minor, occurred_at) VALUES ('t-old', $at, 'old', "
      "'expense', 5, '2026-12-01T00:00:00.000Z')",
    );
    await transfer(BackupStoreImpl(from), BackupStoreImpl(to));
    expect(await column(to, 'SELECT id FROM accounts'), ['a1']);
    expect(await column(to, 'SELECT id FROM transactions'), ['t1']);
  });

  test('the PIN and the model stay with their own phone', () async {
    await setting(from, 'applock.hash', 'theirs');
    await setting(from, 'ai_selected_model_id', 'theirs');
    await setting(from, 'voice_explained', 'true');
    await setting(from, 'app.theme', 'dark');
    await setting(to, 'applock.hash', 'mine');
    await setting(to, 'week_start_day', '1');

    final store = BackupStoreImpl(from);
    expect(jsonEncode(await store.dump()), isNot(contains('theirs')));
    await transfer(store, BackupStoreImpl(to));
    expect(await settings(to), {'applock.hash': 'mine', 'app.theme': 'dark'});
  });

  test('a crafted file cannot set this phone\'s PIN', () async {
    await setting(to, 'applock.hash', 'mine');
    await BackupStoreImpl(to).restore({
      'app_settings': [
        {
          'id': 'x',
          'created_at': '2026-12-01T00:00:00.000Z',
          'updated_at': '2026-12-01T00:00:00.000Z',
          'setting_key': 'applock.salt',
          'setting_value': 'evil',
        },
      ],
    });
    expect(await settings(to), {'applock.hash': 'mine'});
  });

  test('counted steps travel, the sensor readings do not', () async {
    await setting(
      from,
      'steps.log',
      jsonEncode({
        'automatic': true,
        'goal': 9000,
        'lastCounter': 123456,
        'lastAt': '2026-12-01T00:00:00.000Z',
        'days': {'2026-12-01': 4000},
        'walkStartedAt': '2026-12-01T00:00:00.000Z',
        'walkSteps': 12,
      }),
    );
    await transfer(BackupStoreImpl(from), BackupStoreImpl(to));
    final log = jsonDecode((await settings(to))['steps.log']!);
    expect(log['goal'], 9000);
    expect(log['days'], {'2026-12-01': 4000});
    expect(log['automatic'], false);
    expect(log['lastCounter'], isNull);
    expect(log['walkStartedAt'], isNull);
    expect(log['walkSteps'], 0);
  });

  test('a bad row changes nothing', () async {
    await account(to, 'old');
    final tables = await BackupStoreImpl(from).dump();
    (tables['transactions']! as List).add({'id': 'broken'});
    await expectLater(BackupStoreImpl(to).restore(tables), throwsA(anything));
    expect(await column(to, 'SELECT id FROM accounts'), ['old']);
  });

  test('a row pointing at nothing changes nothing', () async {
    await account(to, 'old');
    final tables = await BackupStoreImpl(from).dump();
    tables['accounts'] = <Object?>[];
    await expectLater(BackupStoreImpl(to).restore(tables), throwsA(anything));
    expect(await column(to, 'SELECT id FROM accounts'), ['old']);
  });

  test('unknown tables and columns are ignored', () async {
    final tables = await BackupStoreImpl(from).dump();
    tables['no_such_table'] = [
      {'id': 'x'},
    ];
    ((tables['accounts']! as List).first as Map)['"); DROP TABLE accounts;--'] =
        1;
    await BackupStoreImpl(to).restore(tables);
    expect(await column(to, 'SELECT id FROM accounts'), ['a1']);
  });

  test('screens watching a table hear of the restore', () async {
    final seen = <int>[];
    final watching = to
        .customSelect('SELECT COUNT(*) FROM accounts', readsFrom: {to.accounts})
        .watchSingle()
        .listen((r) => seen.add(r.data.values.first as int));
    await pumpEventQueue();
    await transfer(BackupStoreImpl(from), BackupStoreImpl(to));
    await pumpEventQueue();
    await watching.cancel();
    expect(seen.last, 1);
  });

  group('the file', () {
    const codec = BackupCodec(iterations: 10);
    BackupService service(AppDatabase db) => BackupService(
      BackupStoreImpl(db),
      codec: codec,
      now: () => DateTime(2026, 12, 6),
    );

    test('one phone to another, through a password', () async {
      final file = await service(from).create('password1');
      await service(to).restore(file, 'password1');
      expect(await column(to, 'SELECT id FROM accounts'), ['a1']);
      expect(service(from).fileName(), 'lifeos-2026-12-06.lifeos');
    });

    test('from a newer database version', () async {
      final file = await codec.seal({
        'schema': from.schemaVersion + 1,
        'tables': <String, Object?>{},
      }, 'password1');
      await account(to, 'old');
      await expectLater(
        service(to).restore(file, 'password1'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.problem,
            'problem',
            BackupProblem.newer,
          ),
        ),
      );
      expect(await column(to, 'SELECT id FROM accounts'), ['old']);
    });

    test('opened but not a backup inside', () async {
      final file = await codec.seal({'hello': 1}, 'password1');
      await expectLater(
        service(to).restore(file, 'password1'),
        throwsA(isA<BackupException>()),
      );
    });
  });
}
