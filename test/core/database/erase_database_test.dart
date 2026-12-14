import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/erase_database.dart';

import '../../support/in_memory_secure_key_store.dart';

void main() {
  late Directory dir;
  late File db;
  late InMemorySecureKeyStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lifeos_erase_test');
    db = File('${dir.path}/lifeos.sqlite');
    store = InMemorySecureKeyStore()..values['database_key'] = 'k';
  });
  tearDown(() => dir.delete(recursive: true));

  Future<void> make(List<String> names) async {
    for (final n in names) {
      await File('${dir.path}/$n').writeAsString('x');
    }
  }

  test('deletes the database, its companion files and the key', () async {
    await make([
      'lifeos.sqlite',
      'lifeos.sqlite-wal',
      'lifeos.sqlite-shm',
      'lifeos.sqlite-journal',
    ]);
    await eraseDatabase(db, store);
    expect(dir.listSync(), isEmpty);
    expect(store.values, isEmpty);
  });

  test('works when only some of the files exist', () async {
    await make(['lifeos.sqlite']);
    await eraseDatabase(db, store);
    expect(dir.listSync(), isEmpty);
    expect(store.values, isEmpty);
  });

  test('works when nothing exists at all', () async {
    store.values.clear();
    await eraseDatabase(db, store);
    expect(dir.listSync(), isEmpty);
  });

  test('leaves other files alone', () async {
    await make(['lifeos.sqlite', 'other.txt']);
    await eraseDatabase(db, store);
    expect(dir.listSync().map((e) => e.uri.pathSegments.last), ['other.txt']);
  });

  test('the files are deleted before the key', () async {
    await make(['lifeos.sqlite']);
    store.failWrites = false;
    final failing = _DeleteFails(store);
    await expectLater(eraseDatabase(db, failing), throwsStateError);
    expect(db.existsSync(), isFalse, reason: 'files already gone');
    expect(store.values['database_key'], 'k', reason: 'key still there');
  });
}

class _DeleteFails extends InMemorySecureKeyStore {
  _DeleteFails(this.inner);
  final InMemorySecureKeyStore inner;
  @override
  Future<void> delete(String name) async => throw StateError('keystore');
}
