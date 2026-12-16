import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';
import 'package:lifeos/shared/time/user_clock.dart';

/// "last Friday", "2 months ago", "5 December".
void main() {
  final service = QuickAddService(
    lexicon: QuickLexicon.parse(
      File('assets/quickadd/lexicon.json').readAsStringSync(),
    ),
  );
  // Sunday 13 December 2026.
  const sunday = CalendarDay(2026, 12, 13);

  Future<List<ProposedItem>> run(String text, [CalendarDay? today]) async =>
      (await service.understand(
        text,
        QuickAddContext(today: today ?? sunday),
      )).items;

  Future<void> expense(
    String text,
    int day,
    double amount, {
    CalendarDay? today,
  }) async {
    final items = await run(text, today);
    expect(items, hasLength(1), reason: text);
    final i = items.single;
    expect((i.dayOffset, i.amount), (day, amount), reason: text);
  }

  test('last week', () async {
    await expense('lunch 250 last week', -7, 250);
    await expense('গত সপ্তাহে ২৫০ টাকা খাবার', -7, 250);
    await expense('goto soptahe lunch 250', -7, 250);
  });

  test('a span of a week is not one day', () async {
    await expense('lunch 250 in the last week', 0, 250);
    await expense('lunch 250 for last week', 0, 250);
    await expense('গত সপ্তাহ ধরে ২৫০ টাকা খাবার', 0, 250);
  });

  test('hours "last week" are a week of work, not one day', () async {
    expect((await run('last week worked 40 hours')).single.dayOffset, 0);
    expect((await run('worked 4 hours last friday')).single.dayOffset, -2);
    expect((await run('weight 70 kg last week')).single.dayOffset, -7);
  });

  test('last and a weekday', () async {
    await expense('lunch 250 last friday', -2, 250);
    await expense('lunch 250 last saturday', -1, 250);
    await expense('lunch 250 last monday', -6, 250);
    // Today is Sunday: last Sunday is a week back.
    await expense('lunch 250 last sunday', -7, 250);
    await expense('গত শুক্রবার ২৫০ টাকা খাবার', -2, 250);
    await expense('গত শুক্রবারে ২৫০ টাকা খাবার', -2, 250);
    await expense('goto shukrobar lunch 250', -2, 250);
  });

  test('months ago is the same date, or the last day of that month', () async {
    await expense('rent 5000 2 months ago', -61, 5000);
    await expense('৩ মাস আগে ৫০০০ টাকা ভাড়া', -91, 5000);
    await expense(
      'rent 5000 1 month ago',
      -31,
      5000,
      today: const CalendarDay(2026, 3, 31),
    );
    await expense(
      'rent 5000 a month ago',
      -31,
      5000,
      today: const CalendarDay(2026, 1, 15),
    );
  });

  test('a written date', () async {
    await expense('lunch 250 5 december', -8, 250);
    await expense('lunch 250 december 5', -8, 250);
    await expense('5th dec lunch 250', -8, 250);
    await expense('lunch 250 5th of december', -8, 250);
    await expense('৫ ডিসেম্বর ২৫০ টাকা খাবার', -8, 250);
    await expense('৫ই ডিসেম্বরে ২৫০ টাকা খাবার', -8, 250);
    await expense('lunch 250 13 december', 0, 250);
    await expense('lunch 250 10 sept', -94, 250);
  });

  test('a date still to come means last year\'s', () async {
    await expense('lunch 250 14 december', -364, 250);
  });

  test('a year, when there is one', () async {
    await expense('lunch 250 5 december 2025', -373, 250);
    await expense('lunch 250 december 5 2025', -373, 250);
  });

  test('a number after the date is money when no other is there', () async {
    await expense('rent 5 december 2000', -8, 2000);
  });

  test('what is not a date', () async {
    // No such day.
    // No such day: it stays today.
    await expense('lunch 250 31 february', 0, 250);
    await expense('december 20 taka lunch', 0, 20);
    await expense('lunch 250 may be', 0, 250);
    await expense('lunch 20 may be', 0, 20);
    // A year still to come.
    final later = await run('lunch 250 5 december 2027');
    expect([for (final i in later) i.dayOffset], everyElement(0));
  });

  test('the date is not the title', () async {
    for (final text in [
      'lunch 250 last week',
      'lunch 250 last friday',
      'lunch 250 5 december',
      'lunch 250 december 5',
      'lunch 250 2 months ago',
    ]) {
      expect((await run(text)).single.what, 'lunch', reason: text);
    }
  });

  test('a date alone carries to the next thing', () async {
    final items = await run('5 december, lunch 250, bus 50');
    expect([for (final i in items) i.dayOffset], [-8, -8]);
    expect([for (final i in items) i.amount], [250, 50]);
  });

  test('without today the words still do not become money', () async {
    for (final text in [
      'lunch 250 5 december',
      'lunch 250 december 5',
      'lunch 250 2 months ago',
      'lunch 250 last friday',
    ]) {
      final r = await service.understand(text, const QuickAddContext());
      expect(r.items.single.amount, 250, reason: text);
      expect(r.items.single.dayOffset, 0, reason: text);
    }
  });
}
