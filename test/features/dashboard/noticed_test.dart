import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/dashboard/domain/noticed.dart';
import 'package:lifeos/shared/time/user_clock.dart';

/// Saturday 12 December 2026 starts the week; today is Monday the 14th.
const weekStart = CalendarDay(2026, 12, 12);
const today = CalendarDay(2026, 12, 14);

CategorySpendOn spend(int day, int minor, [String id = 'food']) =>
    (day: CalendarDay(2026, 12, day), categoryId: id, amountMinor: minor);

CategoryChange? change(List<CategorySpendOn> spends, {CalendarDay? on}) =>
    Noticed.categoryChange(spends, weekStart: weekStart, today: on ?? today);

/// Nights and spending for the days before [today]: [short] days after little
/// sleep, then [long] after enough, going back one day at a time.
SleepSpending? sleep({
  List<int> short = const [900, 900, 900, 900, 900],
  List<int> long = const [500, 500, 500, 500, 500],
  int shortMinutes = 300,
  int longMinutes = 420,
}) {
  final nights = <CalendarDay, int>{};
  final spent = <CalendarDay, int>{};
  var day = today;
  for (final (amounts, minutes) in [
    (short, shortMinutes),
    (long, longMinutes),
  ]) {
    for (final amount in amounts) {
      day = day.addDays(-1);
      nights[day] = minutes;
      spent[day] = amount;
    }
  }
  // Something spent long ago, so every night above counts.
  spent[today.addDays(-59)] = 1;
  return Noticed.sleepSpending(nights: nights, spentOn: spent, today: today);
}

void main() {
  group('category change', () {
    test('more than in the same days last week', () {
      final found = change([spend(5, 1000), spend(12, 900), spend(13, 600)])!;
      expect(found.categoryId, 'food');
      expect(found.nowMinor, 1500);
      expect(found.beforeMinor, 1000);
      expect(found.up, isTrue);
    });

    test('less', () {
      final found = change([spend(5, 1000), spend(6, 1000), spend(12, 500)])!;
      expect(found.up, isFalse);
      expect(found.nowMinor, 500);
    });

    test('only the same days of last week count', () {
      // The 8th is last Tuesday: this week has not reached Tuesday.
      final found = change([
        spend(5, 1000),
        spend(8, 9000),
        spend(12, 900),
        spend(13, 600),
      ])!;
      expect(found.beforeMinor, 1000);
    });

    test('the third day of both weeks is included', () {
      final found = change([spend(7, 1000), spend(14, 900), spend(14, 900)])!;
      expect(found.beforeMinor, 1000);
      expect(found.nowMinor, 1800);
    });

    test('nothing after today or before last week', () {
      expect(change([spend(4, 1000), spend(12, 900), spend(13, 900)]), isNull);
      final found = change([
        spend(5, 1000),
        spend(12, 900),
        spend(13, 600),
        spend(15, 5000),
      ])!;
      expect(found.nowMinor, 1500);
    });

    test('not in the first two days of a week', () {
      final spends = [spend(5, 1000), spend(12, 2000), spend(13, 2000)];
      expect(change(spends, on: const CalendarDay(2026, 12, 13)), isNull);
      expect(change(spends), isNotNull);
    });

    test('needs three payments', () {
      expect(change([spend(5, 1000), spend(12, 3000)]), isNull);
    });

    test('a small change is ordinary; a quarter is not', () {
      expect(change([spend(5, 1000), spend(12, 600), spend(13, 649)]), isNull);
      expect(
        change([spend(5, 1000), spend(12, 600), spend(13, 650)]),
        isNotNull,
      );
    });

    test('a category must be in both weeks', () {
      expect(change([spend(12, 100), spend(13, 100), spend(14, 100)]), isNull);
      expect(change([spend(5, 100), spend(6, 100), spend(7, 100)]), isNull);
    });

    test('the largest move wins', () {
      final found = change([
        spend(5, 100),
        spend(12, 200),
        spend(13, 200),
        spend(5, 5000, 'transport'),
        spend(12, 1000, 'transport'),
        spend(13, 1000, 'transport'),
        spend(5, 1000, 'bills'),
        spend(12, 800, 'bills'),
        spend(13, 800, 'bills'),
      ])!;
      expect(found.categoryId, 'transport');
    });
  });

  group('sleep and spending', () {
    test('clearly more after short nights', () {
      final found = sleep()!;
      expect(found.shortDays, 5);
      expect(found.afterShortMinor, 900);
      expect(found.otherMinor, 500);
    });

    test('five days are needed on each side', () {
      expect(sleep(short: [900, 900, 900, 900]), isNull);
      expect(sleep(long: [500, 500, 500, 500]), isNull);
    });

    test('six hours is not short', () {
      expect(sleep(shortMinutes: 360), isNull);
      expect(sleep(shortMinutes: 359), isNotNull);
    });

    test('a quarter more is needed', () {
      expect(sleep(short: List.filled(5, 624)), isNull);
      expect(sleep(short: List.filled(5, 625)), isNotNull);
    });

    test('nothing spent on either side is no pattern', () {
      expect(sleep(short: List.filled(5, 0), long: List.filled(5, 0)), isNull);
    });

    test('one large purchase does not make a pattern', () {
      expect(sleep(short: [500, 500, 500, 500, 90000]), isNull);
    });

    test('today, old nights and days before the first record are left out', () {
      SleepSpending? run(int Function(int) offset, {int firstBack = 90}) {
        final nights = <CalendarDay, int>{};
        final spent = <CalendarDay, int>{today.addDays(-firstBack): 1};
        for (var i = 0; i < 5; i++) {
          nights[today.addDays(-10 - i)] = 420;
          spent[today.addDays(-10 - i)] = 500;
        }
        for (var i = 0; i < 5; i++) {
          final day = today.addDays(offset(i));
          nights[day] = 300;
          spent[day] = 900;
        }
        return Noticed.sleepSpending(
          nights: nights,
          spentOn: spent,
          today: today,
        );
      }

      expect(run((i) => -1 - i), isNotNull);
      expect(run((i) => -i), isNull, reason: 'today is not over');
      expect(run((i) => -56 - i), isNotNull, reason: 'the 60th day back');
      expect(run((i) => -57 - i), isNull);
      // Spending was first recorded on the 4th of the short nights.
      final nights = <CalendarDay, int>{
        for (var i = 1; i <= 10; i++) today.addDays(-i): i <= 5 ? 420 : 300,
      };
      expect(
        Noticed.sleepSpending(
          nights: nights,
          spentOn: {today.addDays(-9): 900},
          today: today,
        ),
        isNull,
      );
    });

    test('no spending at all', () {
      expect(
        Noticed.sleepSpending(nights: {}, spentOn: {}, today: today),
        isNull,
      );
    });
  });
}
