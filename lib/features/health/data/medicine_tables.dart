import 'package:drift/drift.dart';

import '../../../core/database/converters/utc_iso_converter.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/medicine.dart';

/// A medicine and when it is taken.
@DataClassName('MedicineRow')
class Medicines extends Table with BaseColumns {
  TextColumn get name => text()();
  TextColumn get dose => text().withDefault(const Constant(''))();

  /// Times of day as minutes since midnight, comma separated: "480,1260".
  TextColumn get times => text()();
  TextColumn get food => textEnum<FoodRelation>()();

  /// `YYYY-MM-DD` in the user's calendar.
  TextColumn get startDate => text()();

  /// The last day it is taken (included), or empty when it goes on.
  TextColumn get endDate => text().nullable()();
  BoolColumn get remind => boolean().withDefault(const Constant(true))();
}

/// The user's answer for one dose. At most one live row per medicine, day
/// and time.
@DataClassName('DoseLogRow')
@TableIndex(name: 'medicine_logs_day', columns: {#logDate, #medicineId})
class MedicineLogs extends Table with BaseColumns {
  TextColumn get medicineId => text().references(Medicines, #id)();
  TextColumn get logDate => text()();
  IntColumn get slotMin => integer()();
  TextColumn get status => textEnum<DoseStatus>()();
  TextColumn get loggedAt => text().map(const UtcIsoConverter())();
}
