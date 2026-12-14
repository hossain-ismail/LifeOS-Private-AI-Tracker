import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A small place for secrets that lives in the Android Keystore.
///
/// This is the only file that knows about `flutter_secure_storage`. If that
/// package ever stops working, only this file changes, and tests use an
/// in-memory copy (see `test/support/in_memory_secure_key_store.dart`).
abstract class SecureKeyStore {
  /// The secret saved under [name], or null if there is none.
  Future<String?> read(String name);

  /// Saves [value] under [name], replacing what was there.
  Future<void> write(String name, String value);

  /// Removes the secret saved under [name]. Does nothing if there is none.
  Future<void> delete(String name);
}

/// The real store. The values are encrypted with a key that never leaves the
/// Android Keystore, and are kept in the app's private storage.
class AndroidKeystoreKeyStore implements SecureKeyStore {
  const AndroidKeystoreKeyStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String value) =>
      _storage.write(key: name, value: value);

  @override
  Future<void> delete(String name) => _storage.delete(key: name);
}
