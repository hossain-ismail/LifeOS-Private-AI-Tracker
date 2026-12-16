import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/clause_parser.dart';
import 'package:lifeos/features/ai/quickadd/domain/number_words.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';
import 'package:lifeos/features/ai/quickadd/domain/segmenter.dart';

QuickLexicon _lexicon() =>
    QuickLexicon.parse(File('assets/quickadd/lexicon.json').readAsStringSync());

void main() {
  group('NumberWords', () {
    String c(String s) => NumberWords.convert(s);

    test('attached forms', () {
      expect(c('goru mangsho atsho taka'), 'goru mangsho 800 taka');
      expect(c('আটশো টাকা'), '800 টাকা');
      expect(c('panchsho'), '500');
      expect(c('একশো'), '100');
    });
    test('a unit and a multiplier as two words', () {
      expect(c('দুই হাজার টাকা'), '2000 টাকা');
      expect(c('tin sho taka'), '300 taka');
      expect(c('dui hajar'), '2000');
      expect(c('dosh hajar'), '10000');
      expect(c('dosh sho'), '1000');
    });
    test('a digit and a multiplier', () {
      expect(c('5 hajar'), '5000');
      expect(c('1.5 lakh'), '150000');
      expect(c('2 হাজার'), '2000');
    });
    test('a thousand on its own, and thousands with hundreds', () {
      expect(c('hajar taka'), '1000 taka');
      expect(c('dui hajar panchsho'), '2500');
      expect(c('2000 500'), '2500');
    });
    test('half and one-and-a-half', () {
      expect(c('der ghonta'), '1.5 ghonta');
      expect(c('দেড় ঘণ্টা'), '1.5 ঘণ্টা');
      expect(c('আড়াই ঘণ্টা'), '2.5 ঘণ্টা');
      expect(c('arai ghonta'), '2.5 ghonta');
      expect(c('সাড়ে ৩'.replaceAll('৩', '3')), '3.5');
      expect(c('sare 4 ghonta'), '4.5 ghonta');
    });
    test('unclear words are NOT turned into numbers', () {
      expect(c('gorur mangsho at show taka'), 'gorur mangsho at show taka');
      expect(c('ek hali dim'), 'ek hali dim');
      expect(c('hello world'), 'hello world');
    });
    test('thousands are not merged with numbers that are not hundreds', () {
      expect(c('2000 5.5'), '2000 5.5');
      expect(c('2500 500'), '2500 500');
    });
    test('a thousand is only joined with a smaller number', () {
      expect(c('2000 1000'), '2000 1000');
      expect(c('2000 999'), '2999');
    });
    test('half works only after a whole number', () {
      expect(c('sare 3.5'), 'sare 3.5');
      expect(c('sare ghonta'), 'sare ghonta');
    });
    test('digits alone are untouched', () {
      expect(c('lunch 250 taka'), 'lunch 250 taka');
    });
  });

  group('Segmenter', () {
    test('splits on commas, "and", Banglish ar and the Bangla full stop', () {
      expect(Segmenter.split('a 1, b 2'), ['a 1', 'b 2']);
      expect(Segmenter.split('tea 10 and bus 20'), ['tea 10', 'bus 20']);
      expect(Segmenter.split('chai 10 ar bus 20'), ['chai 10', 'bus 20']);
      expect(Segmenter.split('চা ১০ আর বাস ২০'), ['চা ১০', 'বাস ২০']);
      expect(Segmenter.split('চা ১০। বাস ২০'), ['চা ১০', 'বাস ২০']);
      expect(Segmenter.split('a 1; b 2\nc 3'), ['a 1', 'b 2', 'c 3']);
      expect(Segmenter.split('a 1, then b 2'), ['a 1', 'b 2']);
    });
    test('a comma inside a number is not a split', () {
      expect(Segmenter.split('salary 45,000 taka'), ['salary 45,000 taka']);
      expect(Segmenter.split('a 1,000, b 2'), ['a 1,000', 'b 2']);
    });
    test('empty and symbol-only parts are dropped', () {
      expect(Segmenter.split(',, ,'), isEmpty);
      expect(Segmenter.split('a 1, , b 2'), ['a 1', 'b 2']);
      expect(Segmenter.split(''), isEmpty);
    });
    test('words that only contain "and" or "ar" are not split points', () {
      expect(Segmenter.split('sandal 200'), ['sandal 200']);
      expect(Segmenter.split('market 100'), ['market 100']);
      expect(Segmenter.split('Anderson 50'), ['Anderson 50']);
    });
  });

  group('QuickLexicon', () {
    final lex = _lexicon();
    test('loads every list and the accounts', () {
      expect(lex.list('currency'), isNotEmpty);
      expect(lex.list('pulse'), isNotEmpty);
      expect(
        lex.accounts.keys,
        containsAll(['bkash', 'nagad', 'bank', 'cash']),
      );
      expect(
        lex.categories['expense']!.keys,
        containsAll(['Food', 'Transport', 'Health']),
      );
      expect(lex.categories['time']!.keys, contains('Learning'));
      expect(lex.list('does-not-exist'), isEmpty);
    });
    test('a missing list is reported', () {
      expect(
        () => QuickLexicon.parse('{"accounts":{},"categories":{}}'),
        throwsFormatException,
      );
    });
    test('word forms are normalised the same way as the message', () {
      expect(lex.accounts['bkash'], contains('বিকাশ'));
      expect(lex.accounts['bkash']!.every((w) => w == w.toLowerCase()), isTrue);
    });
    test('the lists hold no job, skill or currency symbol bias', () {
      final all = File('assets/quickadd/lexicon.json')
          .readAsStringSync()
          .toLowerCase();
      for (final bad in ['kotlin', 'flutter', 'coding', 'programmer']) {
        expect(all, isNot(contains(bad)), reason: bad);
      }
    });
  });

  group('ClauseParser', () {
    final p = ClauseParser(_lexicon());
    ProposedItem item(String s) => p.parse(s).item!;

    test('an expense with a price, an account and a category', () {
      final i = item('dupure vat khaisi 250 taka bikash e');
      expect(i.kind, QuickAddKind.expense);
      expect(i.amount, 250);
      expect(i.account, 'bkash');
      expect(i.category, 'Food');
    });
    test('the price is the number next to the currency, not a quantity', () {
      expect(item('chal 5 kg 350 taka').amount, 350);
      expect(item('ডিম এক হালি ৬০ টাকা'.replaceAll('৬০', '60')).amount, 60);
      expect(item('goru mangsho 1 kg atsho taka').amount, 800);
    });
    test('two different prices ask, they are not guessed', () {
      final i = item('bazar 800 naki 1800 taka');
      expect(i.amount, isNull);
      expect(i.missing, [QuickAddField.amount]);
      expect(item('bazar 300 400').amount, isNull);
    });
    test('the same price twice is one price', () {
      expect(item('bazar 300 taka 300').amount, 300);
    });
    test('a spending word with no number asks for the amount', () {
      final i = item('bazar korlam');
      expect(i.kind, QuickAddKind.expense);
      expect(i.amount, isNull);
    });
    test('income words and incoming words', () {
      expect(item('beton paisi 45000 taka bank e').kind, QuickAddKind.income);
      expect(item('sold old phone for 8000 taka').kind, QuickAddKind.income);
      expect(item('got 1200 as a gift').kind, QuickAddKind.income);
      expect(item('bkash e 3000 taka ashlo').kind, QuickAddKind.income);
      expect(item('bought a gift 500 taka').kind, QuickAddKind.expense);
      expect(item('ma ke 5000 taka pathaisi').kind, QuickAddKind.expense);
    });
    test('a transfer between two accounts knows which is the source', () {
      var i = item('bikash theke nogod e 1000 taka nilam');
      expect(
        [i.kind, i.account, i.toAccount],
        [QuickAddKind.transfer, 'bkash', 'nagad'],
      );
      i = item('moved 1000 from nagad to bkash');
      expect([i.account, i.toAccount], ['nagad', 'bkash']);
      i = item('বিকাশ থেকে নগদে ১০০০ টাকা'.replaceAll('১০০০', '1000'));
      expect([i.account, i.toAccount], ['bkash', 'nagad']);
    });
    test('time: hours, minutes and both', () {
      expect(item('studied 2 hours').minutes, 120);
      expect(item('1 ghonta 30 minit coding').minutes, 90);
      expect(item('meeting 45 minutes').minutes, 45);
      expect(item('boi porlam der ghonta').minutes, 90);
      expect(item('office e chilam 9 ghonta').category, 'Work');
    });
    test('sleep beats time', () {
      final i = item('rate ghum hoise 6 ghonta');
      expect(i.kind, QuickAddKind.sleep);
      expect(i.minutes, 360);
      expect(item('ghumalam 8 ghonta').kind, QuickAddKind.sleep);
    });
    test('blood pressure from numbers with a slash, with and without BP', () {
      var i = item('bp 128/82');
      expect([i.systolic, i.diastolic, i.pulse], [128, 82, null]);
      i = item('128/82 pulse 72');
      expect(i.pulse, 72);
      expect(item('prosab 120/80').kind, QuickAddKind.bp);
      // A date-like or fraction-like pair that is not plausible is not a BP.
      expect(p.parse('lunch 1/2 taka').item?.kind, isNot(QuickAddKind.bp));
    });
    test('a pair that cannot be a pressure is not one', () {
      expect(p.parse('lunch 80/120 taka').item?.kind, isNot(QuickAddKind.bp));
      expect(p.parse('40/30').item?.kind, isNot(QuickAddKind.bp));
      expect(p.parse('120/80').item?.kind, QuickAddKind.bp);
      expect(p.parse('60/30').item?.kind, QuickAddKind.bp);
    });
    test('hours written twice are added', () {
      expect(item('worked 1 hour 2 hours').minutes, 180);
    });
    test('a gift or business word with no spending verb is money in', () {
      expect(item('gift 500 taka').kind, QuickAddKind.income);
      expect(item('freelance 7000').kind, QuickAddKind.income);
      expect(item('bought gift 500 taka').kind, QuickAddKind.expense);
    });
    test('the price is the number beside the currency word', () {
      expect(item('bazar 100 400 taka').amount, 400);
      expect(item('bazar taka 100 400').amount, 100);
    });
    test('a transfer names the source by "from" or "theke"', () {
      var i = item('nagad e 500 bkash theke');
      expect([i.account, i.toAccount], ['bkash', 'nagad']);
      i = item('to nagad from bkash 500');
      expect([i.account, i.toAccount], ['bkash', 'nagad']);
      i = item('bkash nagad 500');
      expect([i.account, i.toAccount], ['bkash', 'nagad']);
    });
    test('a lone pulse is an incomplete bp for the service to join', () {
      final i = item('pulse 80');
      expect([i.kind, i.pulse, i.systolic], [QuickAddKind.bp, 80, null]);
    });
    test('glucose with its context', () {
      var i = item('sugar 6.5 fasting');
      expect(
        [i.kind, i.value, i.context],
        [QuickAddKind.glucose, 6.5, 'fasting'],
      );
      i = item('khawar por sugar 7.2'.replaceAll('khawar por', 'after meal'));
      expect(i.context, 'after_meal');
      expect(item('sugar 7').context, isNull);
    });
    test('weight takes the number before kg', () {
      expect(item('weight 70.5 kg').value, 70.5);
      expect(item('ওজন 71 কেজি').value, 71);
    });
    test('exercise by word, and by distance alone', () {
      var i = item('ajke 3 km hetechi');
      expect([i.kind, i.km], [QuickAddKind.exercise, 3]);
      expect(item('gym 45 minutes').minutes, 45);
      expect(item('cycled 12 km').kind, QuickAddKind.exercise);
      expect(item('walked').missing, [QuickAddField.minutes]);
    });
    test('a medicine that was taken, with and without a time', () {
      var i = item('took napa at 9pm');
      expect(
        [i.kind, i.what, i.timeOfDay],
        [QuickAddKind.medicine, 'napa', '21:00'],
      );
      expect(item('napa khaisi shokale').what, 'napa');
      expect(item('took vitamin in the evening').what, 'vitamin');
      expect(item('seclo khelam').what, 'seclo');
      expect(item('napa khaisi 8am').timeOfDay, '08:00');
      expect(item('napa khaisi 12am').timeOfDay, '00:00');
      expect(item('napa khaisi 12pm').timeOfDay, '12:00');
      expect(item('napa khaisi 13pm').timeOfDay, isNull);
    });
    test('buying a medicine is an expense, not taking it', () {
      final i = item('napa 10 taka');
      expect(i.kind, QuickAddKind.expense);
      expect(i.category, 'Health');
    });
    test('days', () {
      expect(p.parse('kalke bazar 500').day, -1);
      expect(p.parse('গতকাল বাজার 500').day, -1);
      expect(p.parse('ajke bazar 500').day, 0);
      expect(p.parse('porshu bazar 500').day, -2);
      expect(p.parse('bazar 500').day, isNull);
    });
    test('a clause with nothing recognisable is not understood', () {
      final r = p.parse('ajke chuti');
      expect(r.understood, isFalse);
      expect(r.numbers, isEmpty);
      expect(p.parse('something 7 odd').understood, isTrue);
    });
    test('numbers are reported for the model\'s checks', () {
      expect(p.parse('chal 5 kg 350 taka').numbers, [5, 350]);
    });
    test('what keeps up to four useful words', () {
      expect(item('rickshaw 80 taka').what, 'rickshaw');
      expect(
        item('rice dal fish soup salad 10 taka').what,
        'rice dal fish soup',
      );
    });
  });
}
