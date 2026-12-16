import 'dart:math';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../../profile/domain/currency.dart';
import '../domain/change_currency.dart';

class ChangeCurrencyImpl implements ChangeCurrency {
  const ChangeCurrencyImpl(this._db);

  final AppDatabase _db;

  @override
  Future<void> call(Currency to) => _db.transaction(() async {
    final profile = await (_db.select(
      _db.userProfiles,
    )..where((p) => p.deletedAt.isNull())).getSingleOrNull();
    if (profile == null || profile.currencyCode == to.code) return;
    final from = Currencies.byCode(profile.currencyCode);
    if (from == null) return;

    // Amounts are kept in the smallest unit, so 500 taka is 50000 but 500 yen
    // is 500. The number the user sees must stay the same.
    final shift = to.minorUnitDigits - from.minorUnitDigits;
    final scale = pow(10, shift.abs()).toInt();
    // [least] keeps what must stay above zero from being rounded away.
    String amount(String column, {int? least}) {
      if (shift == 0) return column;
      if (shift > 0) return '$column * $scale';
      final rounded = 'CAST(ROUND($column / $scale.0) AS INTEGER)';
      return least == null ? rounded : 'MAX($least, $rounded)';
    }

    final now = nowUtcIso();
    Future<void> update(
      TableInfo<Table, Object?> table,
      String set,
      String where,
      String value,
    ) => _db.customUpdate(
      'UPDATE ${table.actualTableName} SET $set, updated_at = ? WHERE $where',
      variables: [Variable<String>(now), Variable<String>(value)],
      updates: {table},
    );

    const old = 'SELECT id FROM accounts WHERE currency_code = ?';
    // What hangs off the old accounts goes first, while they can still be
    // told apart by their currency.
    await update(
      _db.transactionItems,
      'amount_minor = ${amount('amount_minor', least: 1)}',
      'transaction_id IN (SELECT id FROM transactions '
          'WHERE account_id IN ($old))',
      from.code,
    );
    await update(
      _db.transactions,
      'amount_minor = ${amount('amount_minor', least: 1)}',
      'account_id IN ($old)',
      from.code,
    );
    await _db.customUpdate(
      'UPDATE accounts SET currency_code = ?, '
      'opening_balance_minor = ${amount('opening_balance_minor')}, '
      'updated_at = ? WHERE currency_code = ?',
      variables: [
        Variable<String>(to.code),
        Variable<String>(now),
        Variable<String>(from.code),
      ],
      updates: {_db.accounts},
    );
    await _db.customUpdate(
      'UPDATE budgets SET currency_code = ?, '
      'amount_minor = ${amount('amount_minor', least: 1)}, '
      'updated_at = ? WHERE currency_code = ?',
      variables: [
        Variable<String>(to.code),
        Variable<String>(now),
        Variable<String>(from.code),
      ],
      updates: {_db.budgets},
    );
    await _db.customUpdate(
      'UPDATE goals SET currency_code = ?, '
      'target_value = ${amount('target_value', least: 1)}, '
      "updated_at = ? WHERE metric = 'saving' AND currency_code = ?",
      variables: [
        Variable<String>(to.code),
        Variable<String>(now),
        Variable<String>(from.code),
      ],
      updates: {_db.goals},
    );
    await _db.customUpdate(
      'UPDATE user_profile SET currency_code = ?, updated_at = ? WHERE id = ?',
      variables: [
        Variable<String>(to.code),
        Variable<String>(now),
        Variable<String>(profile.id),
      ],
      updates: {_db.userProfiles},
    );
  });
}
