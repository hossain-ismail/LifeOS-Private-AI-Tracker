import 'package:characters/characters.dart';

import '../../../shared/format/number_text.dart';
import 'finance_rules.dart';
import 'transaction.dart';

/// What a transaction may be. Pure functions: no screen, no database.
abstract class TransactionRules {
  static const int maxNoteLength = 200;
  static const int maxItemNameLength = 40;
  static const int maxItems = 50;

  /// Quantities are kept in thousandths; this is about a million units.
  static const int maxQuantityMilli = 999999999;

  /// A date at most this far ahead of now is accepted. A day of room covers
  /// every time zone being ahead of the one the clock was read in.
  static const Duration futureAllowance = Duration(days: 1);

  /// The error for an amount, or null when it is fine.
  static FinanceError? amountProblem(int minor) {
    if (minor <= 0) return FinanceError.amountNotPositive;
    if (minor > AmountParser.maxMinor) return FinanceError.amountTooLarge;
    return null;
  }

  /// Trims a note. An empty note becomes null.
  static String? normalizeNote(String? raw) {
    final text = raw?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  static FinanceError? noteProblem(String? note) =>
      note != null && note.characters.length > maxNoteLength
      ? FinanceError.noteTooLong
      : null;

  static FinanceError? dateProblem(DateTime occurredAt, DateTime now) =>
      occurredAt.isAfter(now.add(futureAllowance))
      ? FinanceError.futureDate
      : null;

  /// Moments are saved to the millisecond. Anything finer would make the
  /// text of two equal moments differ and break range queries.
  static DateTime toMillis(DateTime moment) =>
      DateTime.fromMillisecondsSinceEpoch(
        moment.toUtc().millisecondsSinceEpoch,
        isUtc: true,
      );

  /// The error for one product, or null when it is fine.
  static FinanceError? itemProblem(TransactionItem item) {
    final name = FinanceRules.normalizeName(item.name);
    if (name.isEmpty || name.characters.length > maxItemNameLength) {
      return FinanceError.itemInvalid;
    }
    final quantity = item.quantityMilli;
    if (quantity != null) {
      if (quantity <= 0 || quantity > maxQuantityMilli) {
        return FinanceError.itemInvalid;
      }
      if (item.unit == null) return FinanceError.itemInvalid;
    } else if (item.unit != null) {
      return FinanceError.itemInvalid;
    }
    final amount = item.amountMinor;
    if (amount != null && (amount <= 0 || amount > AmountParser.maxMinor)) {
      return FinanceError.itemInvalid;
    }
    return null;
  }

  static FinanceError? itemsProblem(List<TransactionItem> items) {
    if (items.length > maxItems) return FinanceError.itemInvalid;
    for (final item in items) {
      final problem = itemProblem(item);
      if (problem != null) return problem;
    }
    return null;
  }

  /// The sum of the prices of the products that have one.
  static int itemsPricedTotal(List<TransactionItem> items) =>
      items.fold(0, (sum, item) => sum + (item.amountMinor ?? 0));

  /// True when some products have a price but together they differ from the
  /// transaction's total: worth a gentle warning, not a refusal, because the
  /// user may not know every price.
  static bool itemsDisagree(int totalMinor, List<TransactionItem> items) {
    final priced = items.where((i) => i.amountMinor != null);
    if (priced.isEmpty) return false;
    return itemsPricedTotal(items) != totalMinor;
  }

  /// A product with its name cleaned.
  static TransactionItem cleanItem(TransactionItem item) => TransactionItem(
    name: FinanceRules.normalizeName(item.name),
    quantityMilli: item.quantityMilli,
    unit: item.unit,
    amountMinor: item.amountMinor,
  );
}
