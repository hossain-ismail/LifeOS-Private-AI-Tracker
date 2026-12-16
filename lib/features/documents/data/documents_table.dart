import 'package:drift/drift.dart';

import '../../../core/database/converters/utc_iso_converter.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/document.dart';

/// Text documents the user keeps (prescriptions, reports, notes).
///
/// Unlike other tables there is no soft delete: a deleted document must leave
/// no copy behind, so its row and its search rows are really removed.
@DataClassName('DocumentRow')
class Documents extends Table {
  TextColumn get id => text().clientDefault(newUuid)();

  TextColumn get title => text()();

  TextColumn get docType => textEnum<DocumentType>()();

  TextColumn get body => text()();

  TextColumn get createdAt =>
      text().clientDefault(nowUtcIso).map(const UtcIsoConverter())();

  TextColumn get updatedAt =>
      text().clientDefault(nowUtcIso).map(const UtcIsoConverter())();

  @override
  Set<Column> get primaryKey => {id};
}
