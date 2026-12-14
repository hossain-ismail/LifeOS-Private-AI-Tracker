import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';
import '../domain/account_type.dart';

/// What a transaction was for (Food, Salary...).
@DataClassName('CategoryRow')
class Categories extends Table with BaseColumns {
  /// For the built-in categories: a fixed name such as "food". The text shown
  /// comes from the translations, so it follows the app language. Null for
  /// categories the user made.
  TextColumn get systemKey => text().nullable()();

  /// The name of a category the user made. Null for built-in ones.
  TextColumn get name => text().nullable()();

  TextColumn get type => textEnum<CategoryType>()();

  /// A fixed icon name such as "restaurant" (see the icon list in the app).
  TextColumn get icon => text()();

  /// The colour as an ARGB whole number.
  IntColumn get color => integer()();

  /// For sub-categories later. Not used yet.
  TextColumn get parentId => text().nullable()();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
