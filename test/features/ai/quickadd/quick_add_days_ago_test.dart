import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

/// "lunch 250 3 days ago" is three days ago, not today.
void main() {
  final service = QuickAddService(
    lexicon: QuickLexicon.parse(
      File('assets/quickadd/lexicon.json').readAsStringSync(),
    ),
  );

  Future<List<ProposedItem>> run(String text) async =>
      (await service.understand(text, const QuickAddContext())).items;

  Future<ProposedItem> one(String text) async {
    final items = await run(text);
    expect(items, hasLength(1), reason: text);
    return items.single;
  }

  Future<void> expense(String text, int day, double amount) async {
    final i = await one(text);
    expect(
      (i.kind, i.dayOffset, i.amount),
      (QuickAddKind.expense, day, amount),
      reason: text,
    );
  }

  test('days ago, however it is said', () async {
    await expense('lunch 250 3 days ago', -3, 250);
    await expense('3 days ago lunch 250', -3, 250);
    await expense('lunch 250 three days ago', -3, 250);
    await expense('lunch 250 1 day ago', -1, 250);
    await expense('lunch 250 a day ago', -1, 250);
    await expense('lunch 250 5 days back', -5, 250);
    await expense('lunch 250 2 days before', -2, 250);
    await expense('৩ দিন আগে দুপুরের খাবার ২৫০ টাকা', -3, 250);
    await expense('তিন দিন আগে ২৫০ টাকা খাবার', -3, 250);
    await expense('3 din age lunch 250 taka', -3, 250);
  });

  test('weeks ago', () async {
    await expense('rent 5000 2 weeks ago', -14, 5000);
    await expense('lunch 250 a week ago', -7, 250);
    await expense('১ সপ্তাহ আগে ২৫০ টাকা খাবার', -7, 250);
    await expense('2 soptaho age lunch 250', -14, 250);
  });

  test('further back than a month still keeps its date', () async {
    await expense('lunch 250 45 days ago', -45, 250);
  });

  test('the day before yesterday is two days ago, not one', () async {
    await expense('lunch 250 day before yesterday', -2, 250);
    await expense('the day before yesterday lunch 250', -2, 250);
    await expense('lunch 250 yesterday', -1, 250);
  });

  test('the words of the date are not the title', () async {
    for (final text in [
      'lunch 250 3 days ago',
      'lunch 250 2 weeks back',
      'lunch 250 day before yesterday',
    ]) {
      expect((await one(text)).what, 'lunch', reason: text);
    }
  });

  test('it works for time and weight too', () async {
    final work = await one('worked 5 hours 3 days ago');
    expect(
      (work.kind, work.dayOffset, work.minutes),
      (QuickAddKind.time, -3, 300),
    );
    final weight = await one('weight 70 kg 2 days ago');
    expect(
      (weight.kind, weight.dayOffset, weight.value),
      (QuickAddKind.weight, -2, 70),
    );
  });

  test('a day count with no amount is not turned into a price', () async {
    expect(await run('lunch 3 days ago'), isEmpty);
  });

  test('a range of days is still a range', () async {
    final items = await run('worked 6 hours last 3 days');
    expect([for (final i in items) i.dayOffset], [0, -1, -2]);
  });

  test('"ago" without a number of days changes nothing', () async {
    await expense('lunch 250', 0, 250);
    expect((await one('long ago magazine 250')).dayOffset, 0);
  });
}
