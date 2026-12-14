import 'dart:io';

import '../security/secure_key_store.dart';
import 'key/keystore_key_provider.dart';

/// Deletes the database at [file] (and the extra files SQLite keeps next to
/// it) and then its key. For a user who chose to start fresh because the key
/// was lost.
///
/// The files go first: if the app stops half way, a key without a database is
/// harmless, but a database without its key is the very problem being solved.
Future<void> eraseDatabase(
  File file,
  SecureKeyStore store, {
  String keyName = KeystoreKeyProvider.defaultKeyName,
}) async {
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final part = File('${file.path}$suffix');
    if (await part.exists()) await part.delete();
  }
  await store.delete(keyName);
}
