import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';
import 'app_module_set_converter.dart';

/// The one profile of this phone's user. See `UserProfile` in the domain.
///
/// The table is called `user_profile` (singular, as in the plan) and its row
/// class `UserProfileRow`, because `UserProfile` is the domain entity.
@DataClassName('UserProfileRow')
class UserProfiles extends Table with BaseColumns {
  @override
  String get tableName => 'user_profile';

  /// Optional. Null when the user left it empty.
  TextColumn get name => text().nullable()();

  /// ISO code such as "BDT". The symbol is not saved.
  TextColumn get currencyCode => text()();

  /// IANA id such as "Asia/Dhaka", never an offset.
  TextColumn get timezoneId => text()();

  /// "en" or "bn".
  TextColumn get languageCode => text()();

  /// Text such as "money,time,health" (see [AppModuleSetConverter]).
  TextColumn get enabledModules => text().map(const AppModuleSetConverter())();
}
