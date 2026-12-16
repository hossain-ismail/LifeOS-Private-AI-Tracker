/// Everything the user recorded, as plain tables and rows.
abstract class BackupStore {
  int get schemaVersion;

  /// Table name to its rows.
  Future<Map<String, Object?>> dump();

  /// Puts [tables] in place of everything recorded. All or nothing.
  Future<void> restore(Map<String, Object?> tables);
}
