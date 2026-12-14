import 'package:drift/drift.dart';

import '../../../core/database/tables/base_columns.dart';
import '../domain/account_type.dart';

/// Places the user's money is kept (cash, bKash, a bank...).
///
/// The balance is NOT saved here. It is worked out from
/// [openingBalanceMinor] and the transactions, so it can never disagree with
/// them.
@DataClassName('AccountRow')
class Accounts extends Table with BaseColumns {
  /// The name the user gave it, in the language they typed.
  TextColumn get name => text()();

  TextColumn get type => textEnum<AccountType>()();

  /// ISO code such as "BDT". Every account has one currency.
  TextColumn get currencyCode => text()();

  /// Money already in the account when the user started: a whole number of
  /// the currency's smallest unit (poisha). May be negative.
  IntColumn get openingBalanceMinor =>
      integer().withDefault(const Constant(0))();

  /// Hidden from new entries but kept, because old transactions point to it.
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// Position in the list the user sees (smallest first).
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
