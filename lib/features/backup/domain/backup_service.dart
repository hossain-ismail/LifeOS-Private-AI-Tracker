import 'dart:isolate';
import 'dart:typed_data';

import 'backup_codec.dart';
import 'backup_store.dart';

/// Makes and restores backup files.
class BackupService {
  BackupService(
    this._store, {
    this.codec = const BackupCodec(),
    this.inBackground = true,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final BackupStore _store;
  final BackupCodec codec;

  /// Turning a password into a key takes a moment, so it is done away from the
  /// screen. Widget tests keep it in place.
  final bool inBackground;
  final DateTime Function() _now;

  static const int minPasswordLength = 8;

  /// "lifeos-2026-12-16.lifeos".
  String fileName() {
    final d = _now();
    String two(int n) => '$n'.padLeft(2, '0');
    return 'lifeos-${d.year}-${two(d.month)}-${two(d.day)}.lifeos';
  }

  Future<Uint8List> create(String password) async {
    final content = <String, Object?>{
      'schema': _store.schemaVersion,
      'createdAt': _now().toUtc().toIso8601String(),
      'tables': await _store.dump(),
    };
    final codec = this.codec;
    return inBackground
        ? Isolate.run(() => codec.seal(content, password))
        : codec.seal(content, password);
  }

  Future<void> restore(Uint8List file, String password) async {
    final codec = this.codec;
    final content = inBackground
        ? await Isolate.run(() => codec.open(file, password))
        : await codec.open(file, password);
    final schema = content['schema'];
    final tables = content['tables'];
    if (schema is! int || tables is! Map<String, Object?>) {
      throw const BackupException(BackupProblem.notABackup);
    }
    if (schema > _store.schemaVersion) {
      throw const BackupException(BackupProblem.newer);
    }
    await _store.restore(tables);
  }
}
