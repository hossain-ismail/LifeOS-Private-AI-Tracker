import 'package:drift/drift.dart';

import '../../../core/database/converters/utc_iso_converter.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/transaction_type.dart';
import 'accounts_table.dart';
import 'categories_table.dart';

/// One money movement: an expense, an income, or one of the two rows of a
/// transfer.
@DataClassName('TransactionRow')
@TableIndex(
  name: 'transactions_account_time',
  columns: {#accountId, #occurredAt},
)
@TableIndex(name: 'transactions_time', columns: {#occurredAt})
@TableIndex(name: 'transactions_group', columns: {#transferGroupId})
class Transactions extends Table with BaseColumns {
  TextColumn get accountId => text().references(Accounts, #id)();

  /// The category. Empty for a transfer.
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  TextColumn get type => textEnum<TransactionType>()();

  /// Always greater than zero. Whether it adds or takes away comes from
  /// [type] (and [direction] for a transfer).
  IntColumn get amountMinor => integer()();

  /// Only for a transfer: "outgoing" for the account the money left,
  /// "incoming" for the one it reached.
  TextColumn get direction => textEnum<TransferDirection>().nullable()();

  /// The moment it happened, UTC.
  TextColumn get occurredAt => text().map(const UtcIsoConverter())();

  TextColumn get note => text().nullable()();

  /// Joins the two rows of a transfer. Empty for other transactions.
  TextColumn get transferGroupId => text().nullable()();

  TextColumn get source =>
      textEnum<TransactionSource>().withDefault(const Constant('manual'))();
}

/// A product inside an expense (2 hali eggs for 100). Optional.
@DataClassName('TransactionItemRow')
@TableIndex(name: 'transaction_items_tx', columns: {#transactionId})
class TransactionItems extends Table with BaseColumns {
  TextColumn get transactionId => text().references(Transactions, #id)();

  TextColumn get name => text()();

  /// How much, in thousandths of the unit (2.5 kg is 2500). Empty if the user
  /// did not say.
  IntColumn get quantityMilli => integer().nullable()();

  /// The unit as the user chose it ("hali", "kg"). Empty if no quantity.
  TextColumn get unit => text().nullable()();

  /// The quantity in the product's base unit (hali become pieces), in
  /// thousandths. Lets "how many eggs in total" be worked out later.
  IntColumn get quantityBaseMilli => integer().nullable()();

  /// What this product cost, in small units. Empty if only a total is known.
  IntColumn get amountMinor => integer().nullable()();
}
