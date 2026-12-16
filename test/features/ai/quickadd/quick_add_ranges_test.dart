import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/day_spread.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

void main() {
  group('DaySpread', () {
    const base = ProposedItem(
      kind: QuickAddKind.time,
      what: 'work',
      minutes: 1200,
    );
    List<int> mins(List<ProposedItem> l) => [for (final i in l) i.minutes!];
    List<int> days(List<ProposedItem> l) => [for (final i in l) i.dayOffset];

    test('20 hours over 2 days is 10 and 10, today first', () {
      final r = DaySpread.apply(base, days: 2);
      expect(mins(r), [600, 600]);
      expect(days(r), [0, -1]);
    });
    test('a remainder goes to the most recent days and the sum is kept', () {
      final r = DaySpread.apply(base.copyWith(minutes: 10), days: 3);
      expect(mins(r), [4, 3, 3]);
      expect(mins(r).reduce((a, b) => a + b), 10);
    });
    test('"each" gives every day the full amount', () {
      final r = DaySpread.apply(base, days: 3, each: true);
      expect(mins(r), [1200, 1200, 1200]);
      expect(days(r), [0, -1, -2]);
    });
    test('nothing to spread: no range, one day, too many days', () {
      expect(DaySpread.apply(base, days: null), [base]);
      expect(DaySpread.apply(base, days: 1), [base]);
      expect(DaySpread.apply(base, days: 32), [base]);
      expect(DaySpread.apply(base, days: 31).length, 31);
      expect(DaySpread.apply(base, days: 2).length, 2);
    });
    test('only time records are spread', () {
      const exp = ProposedItem(kind: QuickAddKind.expense, amount: 500);
      expect(DaySpread.apply(exp, days: 3), [exp]);
      const noMinutes = ProposedItem(kind: QuickAddKind.time, what: 'x');
      expect(DaySpread.apply(noMinutes, days: 3), [noMinutes]);
    });
    test('a total too small to give every day a minute is not split', () {
      final small = base.copyWith(minutes: 2);
      expect(DaySpread.apply(small, days: 3), [small]);
    });
  });

  group('the rules end to end', () {
    final lex = QuickLexicon.parse(
      File('assets/quickadd/lexicon.json').readAsStringSync(),
    );
    final service = QuickAddService(lexicon: lex);

    Future<List<ProposedItem>> run(String text) async =>
        (await service.understand(text, const QuickAddContext())).items;
    String show(List<ProposedItem> l) => [
      for (final i in l)
        '${i.kind.name}:${i.amount ?? ''}${i.minutes != null ? 'm${i.minutes}' : ''}@${i.dayOffset}',
    ].join(' ');

    test(
      '"building app almost 15h" is 15 hours of time, not an expense of 15',
      () async {
        expect(show(await run('building app almost 15h')), 'time:m900@0');
      },
    );
    test('"h" works as hours everywhere', () async {
      expect(show(await run('worked 5h')), 'time:m300@0');
      expect(show(await run('studied 2h 30 min')), 'time:m150@0');
    });
    test('last two days working 20h: 10h today and 10h yesterday', () async {
      expect(
        show(await run('last two days working 20h')),
        'time:m600@0 time:m600@-1',
      );
    });
    test('digits, other cue words and Bangla', () async {
      expect(
        show(await run('past 3 days I studied 6 hours')),
        'time:m120@0 time:m120@-1 time:m120@-2',
      );
      expect(
        show(await run('গত দুই দিন ২০ ঘণ্টা কাজ করেছি')),
        'time:m600@0 time:m600@-1',
      );
      expect(
        show(await run('gato 2 din 20 ghonta kaj korlam')),
        'time:m600@0 time:m600@-1',
      );
      expect(
        show(await run('৩ দিনে ৯ ঘণ্টা পড়েছি')),
        'time:m180@0 time:m180@-1 time:m180@-2',
      );
    });
    test('"each day" keeps the full amount per day', () async {
      expect(
        show(await run('last 2 days worked 8 hours each day')),
        'time:m480@0 time:m480@-1',
      );
      expect(
        show(await run('last 2 days worked 8 hours daily')),
        'time:m480@0 time:m480@-1',
      );
    });
    test('"3 days ago" is not a range', () async {
      expect(
        show(await run('3 days ago worked 5 hours')).contains('@0 time'),
        isFalse,
      );
    });
    test('the day count is never read as a price', () async {
      final items = await run('last 3 days I worked 9 hours');
      expect(items.every((i) => i.kind == QuickAddKind.time), isTrue);
      expect(items.every((i) => i.amount == null), isTrue);
    });
    test('a number glued to an unknown unit is not a price', () async {
      final p = await service.understand(
        'lunch 250xyz',
        const QuickAddContext(),
      );
      expect(
        p.items.where((i) => i.kind == QuickAddKind.expense && i.amount == 250),
        isEmpty,
      );
    });
    test('known glued units still work', () async {
      expect(show(await run('lunch 250tk')), 'expense:250.0@0');
      expect(show(await run('lunch 250taka')), 'expense:250.0@0');
    });
    test('"almost" and "about" are not part of what it was', () async {
      final r = await run('rickshaw 80 almost');
      expect(r.single.what, 'rickshaw');
    });
  });
}
