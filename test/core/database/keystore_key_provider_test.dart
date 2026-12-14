import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/key/keystore_key_provider.dart';

import '../../support/in_memory_secure_key_store.dart';

final _hex64 = RegExp(r'^[0-9a-f]{64}$');

void main() {
  late InMemorySecureKeyStore store;
  var databaseExists = false;

  KeystoreKeyProvider provider({Random? random, InMemorySecureKeyStore? on}) =>
      KeystoreKeyProvider(
        store: on ?? store,
        databaseExists: () async => databaseExists,
        random: random,
      );

  setUp(() {
    store = InMemorySecureKeyStore();
    databaseExists = false;
  });

  group('the first run', () {
    test('makes a 64-character hex key and saves it', () async {
      final key = await provider().readKey();
      expect(key, matches(_hex64));
      expect(store.values['database_key'], key);
    });

    test(
      'uses the random source it is given (so it is not a fixed key)',
      () async {
        final a = await provider(random: Random(1)).readKey();
        final b = await provider(
          random: Random(2),
          on: InMemorySecureKeyStore(),
        ).readKey();
        expect(a, isNot(b));
        // Same source, same bytes: proves the key really comes from it.
        final c = await provider(
          random: Random(1),
          on: InMemorySecureKeyStore(),
        ).readKey();
        expect(c, a);
      },
    );

    test('two installs get different keys', () async {
      final keys = <String>{};
      for (var i = 0; i < 50; i++) {
        keys.add(await provider(on: InMemorySecureKeyStore()).readKey());
      }
      expect(keys, hasLength(50));
    });
  });

  group('later runs', () {
    test('give back the same key and do not write again', () async {
      final first = await provider().readKey();
      databaseExists = true; // the first run made the database
      final second = await provider().readKey();
      expect(second, first);
      expect(store.writes, 1);
    });
  });

  group('a lost key', () {
    test('database exists but there is no key: a clear error, and no new '
        'key is made', () async {
      databaseExists = true;
      await expectLater(
        provider().readKey(),
        throwsA(isA<DatabaseKeyLostException>()),
      );
      expect(store.writes, 0);
      expect(store.values, isEmpty);
    });

    test(
      'a damaged saved key with a database present counts as lost',
      () async {
        databaseExists = true;
        store.values['database_key'] = 'not-a-key';
        await expectLater(
          provider().readKey(),
          throwsA(isA<DatabaseKeyLostException>()),
        );
        expect(store.values['database_key'], 'not-a-key', reason: 'untouched');
      },
    );

    test(
      'a damaged saved key and no database: a fresh key replaces it',
      () async {
        store.values['database_key'] = 'not-a-key';
        final key = await provider().readKey();
        expect(key, matches(_hex64));
        expect(store.values['database_key'], key);
      },
    );

    test('key saved but the app stopped before the database was made: the '
        'same key is used', () async {
      final key = await provider().readKey();
      databaseExists = false;
      expect(await provider().readKey(), key);
    });
  });

  group('when the Keystore misbehaves', () {
    test('a write that fails: error, and no database is made', () async {
      store.failWrites = true;
      await expectLater(
        provider().readKey(),
        throwsA(isA<KeyStorageException>()),
      );
    });

    test(
      'a write that is silently lost: error, because the check fails',
      () async {
        store.forgetWrites = true;
        await expectLater(
          provider().readKey(),
          throwsA(isA<KeyStorageException>()),
        );
      },
    );

    test('a read that fails: error, not a new key', () async {
      store.failReads = true;
      await expectLater(
        provider().readKey(),
        throwsA(isA<KeyStorageException>()),
      );
      expect(store.writes, 0);
    });

    test('errors never contain the key', () async {
      // A known key from a known random source.
      final known = await provider(
        random: Random(7),
        on: InMemorySecureKeyStore(),
      ).readKey();

      // The failing store's own error repeats the key it was given, so this
      // only passes if the provider does not pass that error on.
      for (final failure in <void Function(InMemorySecureKeyStore)>[
        (s) => s.failWrites = true,
        (s) => s.forgetWrites = true,
        (s) => s.failReads = true,
      ]) {
        final broken = InMemorySecureKeyStore();
        failure(broken);
        try {
          await provider(random: Random(7), on: broken).readKey();
          fail('should have thrown');
        } catch (error) {
          expect(error.toString(), isNot(contains(known)));
        }
      }
    });

    test('trying again after a failure works', () async {
      store.failWrites = true;
      await expectLater(
        provider().readKey(),
        throwsA(isA<KeyStorageException>()),
      );
      store.failWrites = false;
      final key = await provider().readKey();
      expect(key, matches(_hex64));
    });
  });

  test('two calls at the same moment get one key, written once', () async {
    final p = provider();
    final keys = await Future.wait([p.readKey(), p.readKey(), p.readKey()]);
    expect(keys.toSet(), hasLength(1));
    expect(store.writes, 1);
  });
}
