import 'item_unit.dart';
import 'transaction_type.dart';

/// A product inside an expense. Everything but the name is optional: the
/// user may know only that they bought eggs, or only what they cost.
class TransactionItem {
  const TransactionItem({
    required this.name,
    this.quantityMilli,
    this.unit,
    this.amountMinor,
  });

  final String name;

  /// How much, in thousandths of [unit] (2.5 kg is 2500).
  final int? quantityMilli;
  final ItemUnit? unit;

  /// What this product cost, in small units.
  final int? amountMinor;

  /// The quantity in the unit's base unit, in thousandths (8 pieces for 2
  /// hali is 8000). Null when there is no quantity.
  int? get quantityBaseMilli => (quantityMilli == null || unit == null)
      ? null
      : unit!.toBaseMilli(quantityMilli!);

  /// The price of one base unit (per piece, per kg), in small units, rounded
  /// to the nearest. Null when quantity or price is unknown.
  int? get unitPriceMinor {
    final base = quantityBaseMilli;
    if (base == null || base <= 0 || amountMinor == null) return null;
    return (amountMinor! * 1000 + base ~/ 2) ~/ base;
  }
}

/// One money movement as saved.
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.accountId,
    required this.categoryId,
    required this.amountMinor,
    required this.direction,
    required this.occurredAt,
    required this.note,
    required this.transferGroupId,
    required this.source,
    required this.items,
  });

  final String id;
  final TransactionType type;
  final String accountId;

  /// Null for a transfer.
  final String? categoryId;

  /// Always above zero; the sign comes from [type] and [direction].
  final int amountMinor;
  final TransferDirection? direction;

  /// When it happened, UTC.
  final DateTime occurredAt;
  final String? note;
  final String? transferGroupId;
  final TransactionSource source;
  final List<TransactionItem> items;

  bool get isTransfer => type == TransactionType.transfer;

  /// What this does to its account's balance: plus for income and for money
  /// arriving by transfer, minus for expenses and money leaving.
  int get balanceEffect => switch (type) {
    TransactionType.income => amountMinor,
    TransactionType.expense => -amountMinor,
    TransactionType.transfer =>
      direction == TransferDirection.incoming ? amountMinor : -amountMinor,
  };
}

/// What the user enters for an expense or an income.
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.accountId,
    required this.categoryId,
    required this.amountMinor,
    required this.occurredAt,
    this.note,
    this.items = const [],
    this.source = TransactionSource.manual,
  });

  final TransactionType type;
  final String accountId;
  final String categoryId;
  final int amountMinor;
  final DateTime occurredAt;
  final String? note;
  final List<TransactionItem> items;
  final TransactionSource source;
}

/// What the user enters for a transfer.
class TransferDraft {
  const TransferDraft({
    required this.fromAccountId,
    required this.toAccountId,
    required this.amountMinor,
    required this.occurredAt,
    this.note,
    this.source = TransactionSource.manual,
  });

  final String fromAccountId;
  final String toAccountId;
  final int amountMinor;
  final DateTime occurredAt;
  final String? note;
  final TransactionSource source;
}

/// What happened in a period, for one currency. Transfers are not in it.
class PeriodTotals {
  const PeriodTotals({required this.incomeMinor, required this.expenseMinor});

  final int incomeMinor;
  final int expenseMinor;

  static const zero = PeriodTotals(incomeMinor: 0, expenseMinor: 0);
}

/// How much was spent on one category, in one currency, in a period.
/// [categoryId] is null for the (damaged) case of an expense without one.
class CategorySpend {
  const CategorySpend({
    required this.categoryId,
    required this.currencyCode,
    required this.spentMinor,
  });

  final String? categoryId;
  final String currencyCode;
  final int spentMinor;
}

/// One line of the money list. An expense or an income is one entry; the two
/// rows of a transfer are joined into one entry.
class LedgerEntry {
  const LedgerEntry({required this.transaction, this.toAccountId});

  /// For a transfer, the row of the account the money left.
  final Transaction transaction;

  /// For a transfer, the account the money reached.
  final String? toAccountId;

  bool get isTransfer => transaction.isTransfer;

  /// The row to open when the line is tapped: for a transfer, the group's
  /// id is what identifies it.
  String get key => transaction.transferGroupId ?? transaction.id;

  /// Joins transfer rows that share a group. Rows come newest first and keep
  /// that order. A transfer with only one row left (damaged data) is still
  /// shown, from its single side.
  static List<LedgerEntry> fromRows(List<Transaction> rows) {
    final incoming = <String, Transaction>{
      for (final t in rows)
        if (t.isTransfer &&
            t.direction == TransferDirection.incoming &&
            t.transferGroupId != null)
          t.transferGroupId!: t,
    };
    final entries = <LedgerEntry>[];
    for (final t in rows) {
      if (!t.isTransfer) {
        entries.add(LedgerEntry(transaction: t));
      } else if (t.direction == TransferDirection.outgoing) {
        entries.add(
          LedgerEntry(
            transaction: t,
            toAccountId: incoming[t.transferGroupId]?.accountId,
          ),
        );
      } else if (!_hasOutgoing(rows, t)) {
        // The outgoing half is missing: show what is there.
        entries.add(LedgerEntry(transaction: t));
      }
    }
    return entries;
  }

  static bool _hasOutgoing(List<Transaction> rows, Transaction incoming) =>
      rows.any(
        (r) =>
            r.isTransfer &&
            r.direction == TransferDirection.outgoing &&
            r.transferGroupId == incoming.transferGroupId,
      );
}
