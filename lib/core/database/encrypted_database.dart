import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart' as sqlite;

import 'key/database_key_provider.dart';

/// Applies [hexKey] to a freshly opened [db] and checks that encryption is
/// really active.
///
/// If SQLite3MultipleCiphers is not bundled (for example the build hook in
/// pubspec.yaml is missing), `PRAGMA key` is silently ignored and the file
/// would be saved unencrypted. We refuse to continue in that case.
void applyEncryptionKey(sqlite.CommonDatabase db, String hexKey) {
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hexKey)) {
    throw ArgumentError('The database key must be 64 hex characters.');
  }
  final cipher = db.select('PRAGMA cipher;');
  if (cipher.isEmpty) {
    throw StateError(
      'SQLite3MultipleCiphers is not available, so the database cannot be '
      'encrypted. Check the hooks section in pubspec.yaml.',
    );
  }
  db.execute("PRAGMA key = \"x'$hexKey'\";");
  // Fails right here if the key is wrong or the file is not encrypted with it.
  db.select('SELECT count(*) FROM sqlite_master;');
}

/// Where the app database lives: the app's private documents folder.
Future<File> appDatabaseFile({String name = 'lifeos'}) async {
  final folder = await getApplicationDocumentsDirectory();
  return File(p.join(folder.path, '$name.sqlite'));
}

/// Opens the app database in the app's documents folder, encrypted.
Future<QueryExecutor> openEncryptedAppDatabase(
  DatabaseKeyProvider keyProvider, {
  String name = 'lifeos',
}) async {
  final key = await keyProvider.readKey();
  final file = await appDatabaseFile(name: name);
  return driftDatabase(
    name: name,
    native: DriftNativeOptions(
      databasePath: () async => file.path,
      setup: (db) => applyEncryptionKey(db, key),
    ),
  );
}

/// Opens a database at [file], encrypted. Used by tests.
QueryExecutor openEncryptedFileDatabase(File file, String hexKey) {
  return NativeDatabase(file, setup: (db) => applyEncryptionKey(db, hexKey));
}
