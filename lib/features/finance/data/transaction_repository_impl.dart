import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/item_unit.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import '../domain/transaction_type.dart';
import 'transaction_dao.dart';

Transaction _entity(TransactionWithItems data) {
  final row = data.row;
  return Transaction(
    id: row.id,
    type: row.type,
    accountId: row.accountId,
    categoryId: row.categoryId,
    amountMinor: row.amountMinor,
    direction: row.direction,
    occurredAt: row.occurredAt,
    note: row.note,
    transferGroupId: row.transferGroupId,
    source: row.source,
    items: [
      for (final item in data.items)
        TransactionItem(
          name: item.name,
          quantityMilli: item.quantityMilli,
          unit: ItemUnit.fromName(item.unit),
          amountMinor: item.amountMinor,
        ),
    ],
  );
}

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl(this._db) : _dao = _db.transactionDao;

  final AppDatabase _db;
  final TransactionDao _dao;

  @override
  Stream<List<Transaction>> watch({DateTime? fromUtc, DateTime? toUtc}) => _dao
      .watchList(fromUtc: fromUtc, toUtc: toUtc)
      .map((rows) => rows.map(_entity).toList());

  @override
  Future<Transaction?> byId(String id) async {
    final data = await _dao.byId(id);
    return data == null ? null : _entity(data);
  }

  @override
  Future<List<Transaction>> group(String groupId) async =>
      (await _dao.inGroup(groupId)).map(_entity).toList();

  Future<void> _insertItems(
    String transactionId,
    List<TransactionItem> items,
  ) async {
    for (final item in items) {
      await _dao.insertItem(
        TransactionItemsCompanion.insert(
          transactionId: transactionId,
          name: item.name,
          quantityMilli: Value(item.quantityMilli),
          unit: Value(item.unit?.name),
          quantityBaseMilli: Value(item.quantityBaseMilli),
          amountMinor: Value(item.amountMinor),
        ),
      );
    }
  }

  @override
  Future<Transaction> addSimple(TransactionDraft draft) {
    return _db.transaction(() async {
      final id = newId();
      await _dao.insertRow(
        TransactionsCompanion.insert(
          id: Value(id),
          accountId: draft.accountId,
          categoryId: Value(draft.categoryId),
          type: draft.type,
          amountMinor: draft.amountMinor,
          occurredAt: draft.occurredAt,
          note: Value(draft.note),
          source: Value(draft.source),
        ),
      );
      await _insertItems(id, draft.items);
      return _entity((await _dao.byId(id))!);
    });
  }

  @override
  Future<List<Transaction>> addTransfer(TransferDraft draft) {
    // Both rows in one database transaction: if the second cannot be written
    // the first is rolled back, so there is never half a transfer.
    return _db.transaction(() async {
      final group = newId();
      final outId = newId();
      final inId = newId();
      Future<void> insert(
        String id,
        String account,
        TransferDirection direction,
      ) => _dao.insertRow(
        TransactionsCompanion.insert(
          id: Value(id),
          accountId: account,
          type: TransactionType.transfer,
          amountMinor: draft.amountMinor,
          direction: Value(direction),
          occurredAt: draft.occurredAt,
          note: Value(draft.note),
          transferGroupId: Value(group),
          source: Value(draft.source),
        ),
      );
      await insert(outId, draft.fromAccountId, TransferDirection.outgoing);
      await insert(inId, draft.toAccountId, TransferDirection.incoming);
      return (await _dao.inGroup(group)).map(_entity).toList();
    });
  }

  @override
  Future<void> updateSimple(String id, TransactionDraft draft) {
    return _db.transaction(() async {
      await _dao.updateRow(
        id,
        TransactionsCompanion(
          accountId: Value(draft.accountId),
          categoryId: Value(draft.categoryId),
          type: Value(draft.type),
          amountMinor: Value(draft.amountMinor),
          occurredAt: Value(draft.occurredAt),
          note: Value(draft.note),
        ),
      );
      await _dao.softDeleteItemsOf(id);
      await _insertItems(id, draft.items);
    });
  }

  @override
  Future<void> updateTransfer(String groupId, TransferDraft draft) {
    return _db.transaction(() async {
      for (final data in await _dao.inGroup(groupId)) {
        final outgoing = data.row.direction == TransferDirection.outgoing;
        await _dao.updateRow(
          data.row.id,
          TransactionsCompanion(
            accountId: Value(
              outgoing ? draft.fromAccountId : draft.toAccountId,
            ),
            amountMinor: Value(draft.amountMinor),
            occurredAt: Value(draft.occurredAt),
            note: Value(draft.note),
          ),
        );
      }
    });
  }

  @override
  Future<void> delete(String id) {
    return _db.transaction(() async {
      final data = await _dao.byId(id);
      if (data == null) return;
      final group = data.row.transferGroupId;
      final rows = group == null ? [data] : await _dao.inGroup(group);
      for (final r in rows) {
        await _dao.softDeleteItemsOf(r.row.id);
        await _dao.softDeleteRow(r.row.id);
      }
    });
  }

  @override
  Stream<Map<String, int>> watchBalanceChanges() => _dao.watchBalanceChanges();

  @override
  Stream<Map<String, PeriodTotals>> watchTotals({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _dao
      .watchTotals(fromUtc: fromUtc, toUtc: toUtc)
      .map(
        (m) => {
          for (final e in m.entries)
            e.key: PeriodTotals(
              incomeMinor: e.value.income,
              expenseMinor: e.value.expense,
            ),
        },
      );

  List<CategorySpend> _spends(
    List<({String? category, String code, int spent})> rows,
  ) => [
    for (final r in rows)
      CategorySpend(
        categoryId: r.category,
        currencyCode: r.code,
        spentMinor: r.spent,
      ),
  ];

  @override
  Stream<List<CategorySpend>> watchSpendByCategory({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _dao.watchSpend(fromUtc, toUtc).map(_spends);

  @override
  Future<List<CategorySpend>> spendByCategory({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async => _spends(await _dao.spend(fromUtc, toUtc));

  @override
  Stream<List<CategorySpend>> watchCategoryTotals({
    required TransactionType type,
    required DateTime fromUtc,
    required DateTime toUtc,
  }) {
    // The type goes into the SQL text, so only these two fixed words are ever
    // allowed in; anything else is a mistake in the code.
    if (type == TransactionType.transfer) {
      throw ArgumentError.value(
        type,
        'type',
        'Transfers are not a category total',
      );
    }
    return _dao.watchSpend(fromUtc, toUtc, type: type.name).map(_spends);
  }
}
