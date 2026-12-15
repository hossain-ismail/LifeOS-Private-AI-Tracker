import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/converters/utc_iso_converter.dart';
import 'transactions_table.dart';

part 'transaction_dao.g.dart';

/// A transaction row together with its live items.
class TransactionWithItems {
  const TransactionWithItems(this.row, this.items);

  final TransactionRow row;
  final List<TransactionItemRow> items;
}

/// Database access for transactions. It knows rows, not the domain entity.
@DriftAccessor(tables: [Transactions, TransactionItems])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.attachedDatabase);

  static const _time = UtcIsoConverter();

  /// Transactions with their items, newest first, optionally limited to
  /// `fromUtc <= when < toUtc`.
  JoinedSelectStatement<HasResultSet, dynamic> _joined({
    DateTime? fromUtc,
    DateTime? toUtc,
    Expression<bool>? only,
  }) {
    final query = select(transactions).join([
      leftOuterJoin(
        transactionItems,
        transactionItems.transactionId.equalsExp(transactions.id) &
            transactionItems.deletedAt.isNull(),
      ),
    ]);
    Expression<bool> where = transactions.deletedAt.isNull();
    if (fromUtc != null) {
      where =
          where &
          transactions.occurredAt.isBiggerOrEqual(
            Variable<String>(_time.toSql(fromUtc)),
          );
    }
    if (toUtc != null) {
      where =
          where &
          transactions.occurredAt.isSmallerThan(
            Variable<String>(_time.toSql(toUtc)),
          );
    }
    if (only != null) where = where & only;
    return query
      ..where(where)
      ..orderBy([
        OrderingTerm.desc(transactions.occurredAt),
        OrderingTerm.desc(transactions.createdAt),
        OrderingTerm.asc(transactionItems.createdAt),
        OrderingTerm.asc(transactionItems.id),
      ]);
  }

  List<TransactionWithItems> _group(List<TypedResult> rows) {
    final order = <String>[];
    final byId = <String, TransactionRow>{};
    final items = <String, List<TransactionItemRow>>{};
    for (final r in rows) {
      final tx = r.readTable(transactions);
      if (!byId.containsKey(tx.id)) {
        byId[tx.id] = tx;
        items[tx.id] = [];
        order.add(tx.id);
      }
      final item = r.readTableOrNull(transactionItems);
      if (item != null) items[tx.id]!.add(item);
    }
    return [
      for (final id in order) TransactionWithItems(byId[id]!, items[id]!),
    ];
  }

  Stream<List<TransactionWithItems>> watchList({
    DateTime? fromUtc,
    DateTime? toUtc,
  }) => _joined(fromUtc: fromUtc, toUtc: toUtc).watch().map(_group);

  Future<TransactionWithItems?> byId(String id) async {
    final list = _group(await _joined(only: transactions.id.equals(id)).get());
    return list.isEmpty ? null : list.single;
  }

  Future<List<TransactionWithItems>> inGroup(String groupId) async => _group(
    await _joined(only: transactions.transferGroupId.equals(groupId)).get(),
  );

  Future<void> insertRow(TransactionsCompanion row) =>
      into(transactions).insert(row);

  Future<void> insertItem(TransactionItemsCompanion row) =>
      into(transactionItems).insert(row);

  Future<void> updateRow(String id, TransactionsCompanion changes) =>
      (update(transactions)..where((t) => t.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );

  /// Marks the live items of a transaction as deleted.
  Future<void> softDeleteItemsOf(String transactionId) =>
      (update(transactionItems)..where(
            (i) => i.transactionId.equals(transactionId) & i.deletedAt.isNull(),
          ))
          .write(
            TransactionItemsCompanion(
              deletedAt: Value(DateTime.now().toUtc()),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );

  Future<void> softDeleteRow(String id) =>
      (update(transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

  /// The net change per account from its live transactions. SQLite adds it
  /// up, not Dart, so the balance never drifts from the rows.
  Stream<Map<String, int>> watchBalanceChanges() {
    return customSelect(
      'SELECT account_id, SUM(CASE type '
      "WHEN 'income' THEN amount_minor "
      "WHEN 'expense' THEN -amount_minor "
      "WHEN 'transfer' THEN CASE direction "
      "WHEN 'incoming' THEN amount_minor ELSE -amount_minor END "
      'ELSE 0 END) AS change '
      'FROM transactions WHERE deleted_at IS NULL GROUP BY account_id',
      readsFrom: {transactions},
    ).watch().map(
      (rows) => {
        for (final r in rows)
          r.read<String>('account_id'): r.read<int>('change'),
      },
    );
  }

  /// Income and expense per currency in a period. Transfers are excluded.
  Stream<Map<String, ({int income, int expense})>> watchTotals({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) {
    return customSelect(
      'SELECT a.currency_code AS code, '
      "SUM(CASE WHEN t.type = 'income' THEN t.amount_minor ELSE 0 END) AS income, "
      "SUM(CASE WHEN t.type = 'expense' THEN t.amount_minor ELSE 0 END) AS expense "
      'FROM transactions t JOIN accounts a ON a.id = t.account_id '
      "WHERE t.deleted_at IS NULL AND t.type != 'transfer' "
      'AND t.occurred_at >= ? AND t.occurred_at < ? '
      'GROUP BY a.currency_code',
      variables: [
        Variable<String>(_time.toSql(fromUtc)),
        Variable<String>(_time.toSql(toUtc)),
      ],
      readsFrom: {transactions, db.accounts},
    ).watch().map(
      (rows) => {
        for (final r in rows)
          r.read<String>('code'): (
            income: r.read<int>('income'),
            expense: r.read<int>('expense'),
          ),
      },
    );
  }

  /// The type, start and end are passed as bound values, never spliced into
  /// the text, so nothing typed or chosen can change the query.
  static const _spendSql =
      'SELECT t.category_id AS category, a.currency_code AS code, '
      'SUM(t.amount_minor) AS spent '
      'FROM transactions t JOIN accounts a ON a.id = t.account_id '
      'WHERE t.deleted_at IS NULL AND t.type = ? '
      'AND t.occurred_at >= ? AND t.occurred_at < ? '
      'GROUP BY t.category_id, a.currency_code';

  List<Variable<String>> _range(String type, DateTime from, DateTime to) => [
    Variable<String>(type),
    Variable<String>(_time.toSql(from)),
    Variable<String>(_time.toSql(to)),
  ];

  List<({String? category, String code, int spent})> _spend(
    List<QueryRow> rows,
  ) => [
    for (final r in rows)
      (
        category: r.readNullable<String>('category'),
        code: r.read<String>('code'),
        spent: r.read<int>('spent'),
      ),
  ];

  /// Expense totals per category and currency in a period.
  Stream<List<({String? category, String code, int spent})>> watchSpend(
    DateTime from,
    DateTime to, {
    String type = 'expense',
  }) => customSelect(
    _spendSql,
    variables: _range(type, from, to),
    readsFrom: {transactions, db.accounts},
  ).watch().map(_spend);

  Future<List<({String? category, String code, int spent})>> spend(
    DateTime from,
    DateTime to,
  ) async => _spend(
    await customSelect(
      _spendSql,
      variables: _range('expense', from, to),
      readsFrom: {transactions, db.accounts},
    ).get(),
  );
}
