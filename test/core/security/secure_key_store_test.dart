import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/security/secure_key_store.dart';

import '../../support/in_memory_secure_key_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the in-memory copy used by tests behaves like a store', () {
    test('reads what was written, and null for what was not', () async {
      final store = InMemorySecureKeyStore();
      expect(await store.read('a'), isNull);
      await store.write('a', '1');
      expect(await store.read('a'), '1');
      await store.write('a', '2');
      expect(await store.read('a'), '2', reason: 'replaced');
      await store.delete('a');
      expect(await store.read('a'), isNull);
    });
  });

  group('AndroidKeystoreKeyStore passes the calls on to the package', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('write then read gives the value back', () async {
      const store = AndroidKeystoreKeyStore();
      await store.write('db', 'secret');
      expect(await store.read('db'), 'secret');
    });

    test('a missing name reads as null', () async {
      expect(await const AndroidKeystoreKeyStore().read('nothing'), isNull);
    });

    test('delete removes it', () async {
      const store = AndroidKeystoreKeyStore();
      await store.write('db', 'secret');
      await store.delete('db');
      expect(await store.read('db'), isNull);
    });
  });
}
