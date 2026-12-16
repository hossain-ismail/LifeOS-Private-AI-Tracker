import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/backup_store.dart';

/// Reads and writes every table of the database, so a table added later is
/// backed up without anyone remembering to.
///
/// A backup from an older version restores as it is, because upgrades so far
/// only added tables and columns with defaults. A change that rewrites data
/// must convert old backups here.
class BackupStoreImpl implements BackupStore {
  BackupStoreImpl(this._db);

  final AppDatabase _db;

  static const String _settings = 'app_settings';
  static const String _stepsKey = 'steps.log';

  /// Settings that belong to this phone, not to the user's records: its PIN,
  /// its downloaded model and what it has already explained.
  static bool staysOnPhone(String key) =>
      key.startsWith('applock.') ||
      key.startsWith('backup.') ||
      key == 'ai_selected_model_id' ||
      key == 'voice_explained';

  @override
  int get schemaVersion => _db.schemaVersion;

  @override
  Future<Map<String, Object?>> dump() => _db.transaction(() async {
    final tables = <String, Object?>{};
    for (final table in _db.allTables) {
      final name = table.actualTableName;
      final rows = await _db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = [
        for (final row in rows)
          if (name != _settings ||
              !staysOnPhone(row.data['setting_key'] as String))
            {
              for (final e in row.data.entries)
                e.key: name == _settings && row.data['setting_key'] == _stepsKey
                    ? _portableSteps(e.key, e.value)
                    : _encode(e.value),
            },
      ];
    }
    return tables;
  });

  @override
  Future<void> restore(Map<String, Object?> tables) async {
    await _db.transaction(() async {
      // Rows go in table by table; links between them are checked at the end.
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final table in _db.allTables) {
        final name = table.actualTableName;
        if (name == _settings) {
          await _db.customStatement(
            'DELETE FROM "$name" WHERE setting_key NOT LIKE \'applock.%\' '
            "AND setting_key NOT LIKE 'backup.%' "
            "AND setting_key NOT IN ('ai_selected_model_id', 'voice_explained')",
          );
        } else {
          await _db.customStatement('DELETE FROM "$name"');
        }
      }
      for (final table in _db.allTables) {
        final name = table.actualTableName;
        // Only names the database itself has ever reach the SQL.
        final known = {for (final c in table.$columns) c.name};
        final rows = tables[name];
        if (rows is! List) continue;
        for (final row in rows.cast<Map<String, Object?>>()) {
          if (name == _settings && staysOnPhone('${row['setting_key']}'))
            continue;
          final columns = [
            for (final c in row.keys)
              if (known.contains(c)) c,
          ];
          await _db.customStatement(
            'INSERT INTO "$name" (${columns.map((c) => '"$c"').join(', ')}) '
            'VALUES (${List.filled(columns.length, '?').join(', ')})',
            [for (final c in columns) _decode(row[c])],
          );
        }
      }
    });
    _db.markTablesUpdated(_db.allTables);
  }

  Object? _encode(Object? value) =>
      value is Uint8List ? {'base64': base64Encode(value)} : value;

  Object? _decode(Object? value) =>
      value is Map ? base64Decode(value['base64'] as String) : value;

  /// Counted days and the goal travel; the sensor's numbers and any running
  /// walk belong to the old phone, so counting starts switched off.
  Object? _portableSteps(String column, Object? value) {
    if (column != 'setting_value' || value is! String) return _encode(value);
    try {
      final log = jsonDecode(value) as Map<String, Object?>;
      return jsonEncode({
        ...log,
        'automatic': false,
        'lastCounter': null,
        'lastAt': null,
        'walkStartedAt': null,
        'walkSteps': 0,
      });
    } catch (_) {
      return value;
    }
  }
}
