import 'package:lifeos/core/security/secure_key_store.dart';

/// A [SecureKeyStore] in memory, for tests. It can be told to fail or to
/// forget what it was given, to test the unhappy paths.
class InMemorySecureKeyStore implements SecureKeyStore {
  final Map<String, String> values = {};

  /// Every write throws.
  bool failWrites = false;

  /// Writes seem to work but nothing is kept.
  bool forgetWrites = false;

  /// Every read throws.
  bool failReads = false;

  int reads = 0;
  int writes = 0;

  @override
  Future<String?> read(String name) async {
    reads++;
    if (failReads) throw StateError('keystore unavailable');
    return values[name];
  }

  @override
  Future<void> write(String name, String value) async {
    writes++;
    // A careless real error might repeat the value it was asked to save.
    if (failWrites) throw StateError('keystore unavailable for value $value');
    if (!forgetWrites) values[name] = value;
  }

  @override
  Future<void> delete(String name) async => values.remove(name);
}
