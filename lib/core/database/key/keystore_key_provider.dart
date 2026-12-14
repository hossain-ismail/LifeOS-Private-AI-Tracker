import 'dart:math';

import '../../security/secure_key_store.dart';
import 'database_key_provider.dart';

/// The database key is gone but the database file is still there, so its
/// data can no longer be read. This is not an ordinary failure: trying again
/// will not help, and quietly making a new key would lose the data without
/// the user ever knowing.
class DatabaseKeyLostException implements Exception {
  const DatabaseKeyLostException();

  @override
  String toString() =>
      'DatabaseKeyLostException: the database exists but its key is missing.';
}

/// The key could not be read from or saved to the Keystore. Trying again may
/// work. The message never contains the key.
class KeyStorageException implements Exception {
  const KeyStorageException(this.message);

  final String message;

  @override
  String toString() => 'KeyStorageException: $message';
}

/// Keeps the database key in the Android Keystore.
///
/// First run: makes a random 32-byte key, saves it, reads it back to be sure
/// it was really saved, and only then returns it. Later runs: returns the
/// saved key. The key is never written in the code, in a log or in an error.
class KeystoreKeyProvider implements DatabaseKeyProvider {
  KeystoreKeyProvider({
    required SecureKeyStore store,
    required Future<bool> Function() databaseExists,
    Random? random,
    this.keyName = defaultKeyName,
  }) : _store = store,
       _databaseExists = databaseExists,
       _random = random ?? Random.secure();

  final SecureKeyStore _store;
  final Future<bool> Function() _databaseExists;
  final Random _random;

  /// What the key is called in the Keystore.
  static const defaultKeyName = 'database_key';

  /// The name the key is saved under.
  final String keyName;

  Future<String>? _pending;

  static final _validKey = RegExp(r'^[0-9a-f]{64}$');

  @override
  Future<String> readKey() {
    // Two callers at the same moment must not make two different keys.
    final pending = _pending ??= _load();
    return pending.whenComplete(() => _pending = null);
  }

  Future<String> _load() async {
    final saved = await _guard('read', () => _store.read(keyName));
    if (saved != null && _validKey.hasMatch(saved)) return saved;

    // No usable key. If there is already a database, it belonged to a key we
    // no longer have: say so, never replace the key under it.
    if (await _databaseExists()) throw const DatabaseKeyLostException();

    final key = _newKey();
    await _guard('save', () => _store.write(keyName, key));
    final readBack = await _guard('check', () => _store.read(keyName));
    if (readBack != key) {
      throw const KeyStorageException(
        'The new database key was not saved. The database was not created.',
      );
    }
    return key;
  }

  /// Turns any storage failure into one that cannot carry the key, and keeps
  /// only the kind of the original error.
  Future<T> _guard<T>(String what, Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw KeyStorageException(
        'Could not $what the database key (${error.runtimeType}).',
      );
    }
  }

  String _newKey() {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
