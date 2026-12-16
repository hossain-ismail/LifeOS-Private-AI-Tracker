import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/purchases.dart';
import 'package:lifeos/features/finance/domain/item_unit.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';

/// Things found in the user's own notes and itemised products.
void main() {
  Transaction tx(
    String? note, {
    int minor = 4500,
    List<TransactionItem> items = const [],
    TransactionType type = TransactionType.expense,
  }) => Transaction(
    id: 'x',
    type: type,
    accountId: 'a',
    categoryId: 'c',
    amountMinor: minor,
    direction: null,
    occurredAt: DateTime.utc(2026, 12, 1),
    note: note,
    transferGroupId: null,
    source: TransactionSource.manual,
    items: items,
  );

  group('reading a note', () {
    test('name, quantity and unit', () {
      final n = Purchases.read('Egg (4 pcs)');
      expect((n.name, n.quantity, n.unit), ('egg', 4, 'pcs'));
      final m = Purchases.read('Rice (2.5 kg)');
      expect((m.name, m.quantity, m.unit), ('rice', 2.5, 'kg'));
      final c = Purchases.read('Eggs (4)');
      expect((c.name, c.quantity, c.unit), ('eggs', 4, null));
    });
    test('a plain note is only a name', () {
      final n = Purchases.read('  Bus fare ');
      expect((n.name, n.quantity, n.unit), ('bus fare', null, null));
      expect(Purchases.read('Gift (for mum)').quantity, isNull);
    });
  });

  group('which thing a question names', () {
    String? find(String q, List<String> notes, {Set<String> skip = const {}}) =>
        Purchases.find(q, [for (final n in notes) tx(n)], skip: skip);

    test('a word of a note, singular or plural', () {
      expect(find('how much on rickshaw this year?', ['Rickshaw']), 'rickshaw');
      expect(find('what did eggs cost?', ['Egg (4 pcs)']), 'egg');
      expect(find('the price of an egg', ['Eggs (4)']), 'eggs');
      expect(find('bus fare?', ['Bus fare']), 'fare');
    });
    test('Bengali endings, and not another word that starts the same', () {
      expect(find('ডিমের দাম কত ছিল', ['ডিম']), 'ডিম');
      expect(find('চালের দাম', ['চা']), isNull);
      expect(find('চায়ের দাম', ['চাল']), isNull);
      expect(find('চাটা কত', ['চা']), 'চা');
    });
    test('ordinary words and short words never count', () {
      expect(
        find('how much did I spend this month?', ['Month rent for the flat']),
        isNull,
      );
      expect(find('এই মাসে কত খরচ', ['মাসের খরচ']), isNull);
      expect(find('am I ok', ['ok']), isNull);
    });
    test('words to skip, and words nobody bought', () {
      expect(find('food this month', ['Food'], skip: {'food'}), isNull);
      expect(find('price of mangoes', ['Egg']), isNull);
    });
    test('itemised products are looked in too; income is not', () {
      final t = tx('bazar', items: const [TransactionItem(name: 'Potato')]);
      expect(Purchases.find('potato price', [t]), 'potato');
      expect(
        Purchases.find('potato price', [
          tx('potato', type: TransactionType.income),
        ]),
        isNull,
      );
    });
  });

  group('what was paid', () {
    test('the note: the whole amount', () {
      final p = Purchases.matching(tx('Egg (4 pcs)'), 'egg').single;
      expect(
        (p.amountMinor, p.quantity, p.unit, p.counted),
        (4500, 4, 'pcs', true),
      );
      expect(Purchases.matching(tx('Egg'), 'rice'), isEmpty);
      expect(
        Purchases.matching(tx('Egg', type: TransactionType.income), 'egg'),
        isEmpty,
      );
    });
    test('the product line, not the whole bill', () {
      final t = tx(
        'bazar',
        minor: 90000,
        items: const [
          TransactionItem(
            name: 'Egg',
            quantityMilli: 12000,
            unit: ItemUnit.pcs,
            amountMinor: 15000,
          ),
          TransactionItem(name: 'Rice', amountMinor: 75000),
        ],
      );
      final p = Purchases.matching(t, 'egg').single;
      expect(
        (p.amountMinor, p.quantity, p.itemUnit, p.counted),
        (15000, 12, ItemUnit.pcs, true),
      );
      // The note still finds the whole bill.
      expect(Purchases.matching(t, 'bazar').single.amountMinor, 90000);
    });
    test('a lone product without a price cost what was paid', () {
      final t = tx('x', items: const [TransactionItem(name: 'Egg')]);
      expect(Purchases.matching(t, 'egg').single.amountMinor, 4500);
    });
    test('one of several without a price is not guessed', () {
      final t = tx(
        'Egg and rice',
        items: const [
          TransactionItem(name: 'Egg'),
          TransactionItem(name: 'Rice'),
        ],
      );
      expect(Purchases.matching(t, 'egg'), isEmpty);
    });
    test('a price for one only for things that are counted', () {
      expect(
        Purchases.matching(tx('Rice (5 kg)'), 'rice').single.counted,
        isFalse,
      );
      expect(Purchases.matching(tx('Eggs (4)'), 'eggs').single.counted, isTrue);
      final t = tx(
        'x',
        items: const [TransactionItem(name: 'Milk', unit: ItemUnit.litre)],
      );
      expect(Purchases.matching(t, 'milk').single.counted, isFalse);
    });
  });
}
