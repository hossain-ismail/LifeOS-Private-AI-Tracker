import 'transaction.dart';
import 'transaction_type.dart';

abstract class TransactionRepository {
  /// Transactions newest first (items included), optionally only those with
  /// `fromUtc <= when < toUtc`. Deleted ones never appear. Both rows of a
  /// transfer appear.
  Stream<List<Transaction>> watch({DateTime? fromUtc, DateTime? toUtc});

  Future<Transaction?> byId(String id);

  /// The rows that share [groupId] (the two sides of a transfer).
  Future<List<Transaction>> group(String groupId);

  Future<Transaction> addSimple(TransactionDraft draft);

  /// Both rows of a transfer, or neither.
  Future<List<Transaction>> addTransfer(TransferDraft draft);

  /// Replaces what was entered for the expense or income [id], items too.
  Future<void> updateSimple(String id, TransactionDraft draft);

  /// Changes both rows of the transfer [groupId] together.
  Future<void> updateTransfer(String groupId, TransferDraft draft);

  /// Deletes [id]. For a transfer, both rows.
  Future<void> delete(String id);

  /// What the transactions add to or take from each account: account id to
  /// the net change, in small units. Accounts without transactions are
  /// absent. The opening balance is not in it.
  Stream<Map<String, int>> watchBalanceChanges();

  /// Income and expense per currency in `fromUtc <= when < toUtc`. Transfers
  /// are left out.
  Stream<Map<String, PeriodTotals>> watchTotals({
    required DateTime fromUtc,
    required DateTime toUtc,
  });

  /// What expenses added up to per category and currency in
  /// `fromUtc <= when < toUtc`. Income and transfers are left out.
  Stream<List<CategorySpend>> watchSpendByCategory({
    required DateTime fromUtc,
    required DateTime toUtc,
  });

  Future<List<CategorySpend>> spendByCategory({
    required DateTime fromUtc,
    required DateTime toUtc,
  });

  /// What expenses or incomes added up to per category and currency in
  /// `fromUtc <= when < toUtc`. [type] must be expense or income; transfers
  /// never appear.
  Stream<List<CategorySpend>> watchCategoryTotals({
    required TransactionType type,
    required DateTime fromUtc,
    required DateTime toUtc,
  });
}
