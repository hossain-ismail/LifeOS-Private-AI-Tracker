import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_parser.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_resolver.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

/// "buy 4 pcs egg at 45": the title is the thing, the quantity is kept, and
/// the price is the number that is the price.
void main() {
  final lex = QuickLexicon.parse(
    File('assets/quickadd/lexicon.json').readAsStringSync(),
  );
  final service = QuickAddService(lexicon: lex);

  Future<QuickAddProposal> run(String t) =>
      service.understand(t, const QuickAddContext());

  Future<ProposedItem> one(String t) async {
    final r = await run(t);
    expect(r.items, hasLength(1), reason: t);
    return r.items.single;
  }

  Future<void> expectBuy(
    String text, {
    required String what,
    required double price,
    double? qty,
    String? unit,
  }) async {
    final i = await one(text);
    expect(i.kind, QuickAddKind.expense, reason: text);
    expect(i.what, what, reason: '$text: title');
    expect(i.amount, price, reason: '$text: price');
    expect(i.quantity, qty, reason: '$text: quantity');
    expect(i.quantityUnit, unit, reason: '$text: unit');
  }

  group('the sentence from the bug report', () {
    test('buy 4 pcs egg at 45', () async {
      await expectBuy(
        'buy 4 pcs egg at 45',
        what: 'egg',
        price: 45,
        qty: 4,
        unit: 'pcs',
      );
    });
    test('the title has no verb and no unit word', () async {
      final i = await one('buy 4 pcs egg at 45');
      expect(i.what, isNot(contains('buy')));
      expect(i.what, isNot(contains('pcs')));
    });
  });

  group('quantity with a unit', () {
    test('kilos, litres, dozens, packets', () async {
      await expectBuy(
        'buy 2 kg onion at 120',
        what: 'onion',
        price: 120,
        qty: 2,
        unit: 'kg',
      );
      await expectBuy(
        'bought milk 2 liter 140',
        what: 'milk',
        price: 140,
        qty: 2,
        unit: 'liter',
      );
      await expectBuy(
        '1 dozen banana 90 taka',
        what: 'banana',
        price: 90,
        qty: 1,
        unit: 'dozen',
      );
      await expectBuy(
        'bought 3 packets biscuit for 60',
        what: 'biscuit',
        price: 60,
        qty: 3,
        unit: 'packets',
      );
    });
    test('the unit comes first or the price comes first', () async {
      await expectBuy(
        '4 pcs egg 45',
        what: 'egg',
        price: 45,
        qty: 4,
        unit: 'pcs',
      );
      await expectBuy(
        'egg 45 taka 4 pcs',
        what: 'egg',
        price: 45,
        qty: 4,
        unit: 'pcs',
      );
    });
    test('a plain count word (ta) keeps the number but no unit', () async {
      await expectBuy('dim 12 ta 130 taka', what: 'dim', price: 130, qty: 12);
    });
    test('Bengali', () async {
      await expectBuy(
        'ডিম ৪ পিস ৪৫ টাকা',
        what: 'ডিম',
        price: 45,
        qty: 4,
        unit: 'পিস',
      );
      await expectBuy(
        'ডিম ১ হালি ৫০ টাকা',
        what: 'ডিম',
        price: 50,
        qty: 1,
        unit: 'হালি',
      );
    });
  });

  group('quantity as a bare count', () {
    test('with a price after it', () async {
      await expectBuy('bought 4 eggs for 45', what: 'eggs', price: 45, qty: 4);
      await expectBuy(
        'bought 2 shirts 1500',
        what: 'shirts',
        price: 1500,
        qty: 2,
      );
      await expectBuy('5 coffee 100', what: 'coffee', price: 100, qty: 5);
    });
    test('a buy word with a count and no price asks for the price', () async {
      final r = await run('buy 3 egg');
      expect(r.items, isEmpty);
      expect(r.questions, hasLength(1));
      expect(r.questions.single.item.quantity, 3);
      expect(r.questions.single.item.amount, isNull);
      expect(r.questions.single.missing, [QuickAddField.amount]);
    });
    test('the count of a list item is not its price', () async {
      final r = await run('buy 3 egg and 1 kg rice 90');
      expect(r.items, hasLength(1));
      expect(r.items.single.what, 'rice');
      expect(r.items.single.amount, 90);
      expect(r.questions.single.item.what, 'egg');
      expect(r.questions.single.item.amount, isNull);
    });
  });

  group('a price is still a price', () {
    test('a number right after a spending word is the amount', () async {
      await expectBuy('paid 20 rickshaw', what: 'rickshaw', price: 20);
      await expectBuy('spent 500 on rent', what: 'rent', price: 500);
      await expectBuy('rickshaw 20', what: 'rickshaw', price: 20);
      await expectBuy('coffee 5 taka', what: 'coffee', price: 5);
    });
    test('two bare numbers are still ambiguous: the user is asked', () async {
      final r = await run('lunch 5 100');
      expect(r.items, isEmpty);
    });
    test('"at" / "for" / "dam" point at the price', () async {
      await expectBuy('buy milk at 70', what: 'milk', price: 70);
      await expectBuy('3 pen dam 30', what: 'pen', price: 30, qty: 3);
    });
  });

  group('limits of a bare count', () {
    test('a big number before a word is not taken as a count', () async {
      // 60 is not a count, so there are two prices and the user is asked.
      final r = await run('bought 60 shirts 1500');
      expect(r.items, isEmpty);
      expect(r.questions.single.item.quantity, isNull);
    });
    test(
      'with a buy word and no price, a count over 20 is the price',
      () async {
        final i = await one('bought 30 shirts');
        expect(i.amount, 30);
        expect(i.quantity, isNull);
      },
    );
    test('a fraction before a word is a price, not a count', () async {
      final i = await one('bought 2.5 rice');
      expect(i.amount, 2.5);
      expect(i.quantity, isNull);
    });
    test('the first quantity wins', () async {
      await expectBuy(
        '2 kg onion 1 kg potato 100',
        what: 'onion potato',
        price: 100,
        qty: 2,
        unit: 'kg',
      );
    });
    test('a buy word alone is a purchase that needs a price', () async {
      final r = await run('buy rice');
      expect(r.items, isEmpty);
      expect(r.questions.single.item.kind, QuickAddKind.expense);
      expect(r.questions.single.missing, [QuickAddField.amount]);
    });
    test('"for" points at the price when two numbers are there', () async {
      await expectBuy('ticket 2 for 300', what: 'ticket', price: 300);
      await expectBuy('ticket 2 at 300', what: 'ticket', price: 300);
    });
  });

  group('the title', () {
    test('buy words are not part of it', () async {
      for (final t in [
        'buy rice 90',
        'bought rice 90',
        'purchased rice 90',
        'rice kinlam 90',
        'ভাত কিনলাম ৯০ টাকা',
      ]) {
        final i = await one(t);
        expect(i.what, t.startsWith('ভাত') ? 'ভাত' : 'rice', reason: t);
      }
    });
  });

  group('the saved note', () {
    test('name with a capital and the quantity in brackets', () {
      const base = ProposedItem(
        kind: QuickAddKind.expense,
        amount: 45,
        what: 'egg',
        quantity: 4,
        quantityUnit: 'pcs',
      );
      expect(QuickAddResolver.noteFor(base), 'Egg (4 pcs)');
      expect(
        QuickAddResolver.noteFor(
          const ProposedItem(
            kind: QuickAddKind.expense,
            what: 'eggs',
            quantity: 4,
          ),
        ),
        'Eggs (4)',
      );
      expect(
        QuickAddResolver.noteFor(
          const ProposedItem(
            kind: QuickAddKind.expense,
            what: 'rice',
            quantity: 1.5,
            quantityUnit: 'kg',
          ),
        ),
        'Rice (1.5 kg)',
      );
      expect(
        QuickAddResolver.noteFor(
          const ProposedItem(kind: QuickAddKind.expense, quantity: 4),
        ),
        '4',
      );
      expect(
        QuickAddResolver.noteFor(
          const ProposedItem(kind: QuickAddKind.expense, what: 'tea'),
        ),
        'Tea',
      );
      expect(
        QuickAddResolver.noteFor(
          const ProposedItem(kind: QuickAddKind.expense, amount: 5),
        ),
        isNull,
      );
    });
  });

  group('weights stay weights', () {
    test('"weight 150 lb" is still a weight reading', () async {
      final r = await run('weight 150 lb');
      expect(r.items.single.kind, QuickAddKind.weight);
      expect(r.items.single.value, 150);
    });
    test('"70 kg weight" is a weight, not a purchase', () async {
      final r = await run('weight 70 kg');
      expect(r.items.single.kind, QuickAddKind.weight);
      expect(r.items.single.value, 70);
    });
  });
}
