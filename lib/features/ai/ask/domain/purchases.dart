import '../../../finance/domain/item_unit.dart';
import '../../../finance/domain/transaction.dart';
import '../../../finance/domain/transaction_type.dart';
import '../../guardrails/domain/text_normalizer.dart';

/// A purchase note read back: "Egg (4 pcs)" is egg, 4, pcs.
typedef PurchaseNote = ({String name, double? quantity, String? unit});

/// Finds the things the user has bought in their own notes. Nothing is
/// guessed: a question only names an item the records hold.
class Purchases {
  const Purchases._();

  static final RegExp _quantity = RegExp(
    r'^(.*?)\s*\(\s*(\d+(?:\.\d+)?)\s*([^)]*)\)\s*$',
  );

  static PurchaseNote read(String note) {
    final m = _quantity.firstMatch(TextNormalizer.normalize(note.trim()));
    if (m == null) {
      return (name: note.trim().toLowerCase(), quantity: null, unit: null);
    }
    final unit = m[3]!.trim();
    return (
      name: m[1]!.trim().toLowerCase(),
      quantity: double.parse(m[2]!),
      unit: unit.isEmpty ? null : unit,
    );
  }

  /// Every name the user's expenses hold: itemised products and notes.
  static Iterable<String> _names(List<Transaction> transactions) sync* {
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      for (final i in t.items) {
        yield TextNormalizer.normalize(i.name.trim()).toLowerCase();
      }
      final note = t.note;
      if (note != null) yield read(note).name;
    }
  }

  static bool _bengali(String s) =>
      s.runes.any((r) => r >= 0x0980 && r <= 0x09FF);

  /// What Bengali adds to the end of a word: "of the egg", "the eggs".
  static const Set<String> _endings = {
    'র',
    'ের',
    'টা',
    'টার',
    'টি',
    'টির',
    'গুলো',
    'গুলোর',
    'ে',
    'তে',
    'য়',
  };

  /// "eggs" is "egg", "ডিমের" is "ডিম"; "চাল" is not "চা".
  static bool _same(String asked, String bought) {
    if (asked == bought) return true;
    if (_bengali(bought)) {
      return asked.startsWith(bought) &&
          _endings.contains(asked.substring(bought.length));
    }
    return asked == '${bought}s' ||
        asked == '${bought}es' ||
        bought == '${asked}s' ||
        bought == '${asked}es';
  }

  /// Words a note may hold that are part of any question, not a thing.
  static const Set<String> _ordinary = {
    'the',
    'and',
    'for',
    'from',
    'with',
    'this',
    'that',
    'last',
    'day',
    'days',
    'week',
    'month',
    'year',
    'today',
    'yesterday',
    'money',
    'total',
    'much',
    'how',
    'did',
    'spend',
    'spent',
    'cost',
    'price',
    'paid',
    'pay',
    'buy',
    'bought',
    'taka',
    'what',
    'was',
    'all',
    'new',
    'টাকা',
    'মাস',
    'মাসে',
    'মাসের',
    'দিন',
    'দিনে',
    'সপ্তাহ',
    'সপ্তাহে',
    'বছর',
    'বছরে',
    'আজ',
    'আজকে',
    'গত',
    'এই',
    'কত',
    'মোট',
    'খরচ',
    'দাম',
    'কেনা',
    'mas',
    'mash',
    'din',
    'koto',
    'khoroch',
    'dam',
  };

  /// The word of the user's own notes that [question] names, or null. Words in
  /// [skip] (category names and the like) never count; the longest match wins.
  static String? find(
    String question,
    List<Transaction> transactions, {
    Set<String> skip = const {},
  }) {
    final asked = TextNormalizer.words(
      TextNormalizer.lower(TextNormalizer.normalize(question)),
    );
    String? best;
    for (final name in _names(transactions)) {
      for (final word in name.split(RegExp(r'\s+'))) {
        final long = _bengali(word) ? word.length >= 2 : word.length >= 3;
        if (!long || skip.contains(word) || _ordinary.contains(word)) {
          continue;
        }
        if (asked.any((a) => _same(a, word)) &&
            (best == null || word.length > best.length)) {
          best = word;
        }
      }
    }
    return best;
  }

  static bool _isOf(String name, String item) =>
      name.split(RegExp(r'\s+')).any((w) => _same(w, item));

  /// What [t] says about buying [item]: the matching itemised products, or
  /// else the whole expense when its note names the item.
  static List<Purchase> matching(Transaction t, String item) {
    if (t.type != TransactionType.expense) return const [];
    final products = [
      for (final i in t.items)
        if (_isOf(TextNormalizer.normalize(i.name.trim()).toLowerCase(), item))
          Purchase(
            // A lone product with no price of its own cost what was paid.
            amountMinor:
                i.amountMinor ?? (t.items.length == 1 ? t.amountMinor : null),
            quantity: i.quantityMilli == null ? null : i.quantityMilli! / 1000,
            itemUnit: i.unit,
          ),
    ];
    if (products.isNotEmpty) {
      return [
        for (final p in products)
          if (p.amountMinor != null) p,
      ];
    }
    final note = t.note;
    if (note == null) return const [];
    final read_ = read(note);
    if (!_isOf(read_.name, item)) return const [];
    return [
      Purchase(
        amountMinor: t.amountMinor,
        quantity: read_.quantity,
        unit: read_.unit,
      ),
    ];
  }
}

/// One time something was bought.
class Purchase {
  const Purchase({
    required this.amountMinor,
    this.quantity,
    this.unit,
    this.itemUnit,
  });

  /// Null only while reading; [Purchases.matching] never returns it so.
  final int? amountMinor;
  final double? quantity;

  /// The unit word from a note.
  final String? unit;

  /// The unit of an itemised product.
  final ItemUnit? itemUnit;

  /// Whether a price for one piece makes sense.
  bool get counted {
    if (itemUnit != null) return itemUnit == ItemUnit.pcs;
    const pieces = {
      null,
      'pcs',
      'pc',
      'piece',
      'pieces',
      'ta',
      'টা',
      'টি',
      'পিস',
    };
    return pieces.contains(unit);
  }
}
