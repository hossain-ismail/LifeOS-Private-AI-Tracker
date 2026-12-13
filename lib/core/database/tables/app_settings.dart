import 'package:drift/drift.dart';

import 'base_columns.dart';

/// Simple key/value settings (language, currency, timezone, ...).
/// Features add more settings later without a schema change.
class AppSettings extends Table with BaseColumns {
  TextColumn get settingKey => text().unique()();

  TextColumn get settingValue => text()();
}
