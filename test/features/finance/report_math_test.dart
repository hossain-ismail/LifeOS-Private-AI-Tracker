import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/finance/domain/report_math.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/shared/time/user_clock.dart';

CategorySpend spend(String? category, int amount, {String code = 'BDT'}) =>
    CategorySpend(categoryId: category, currencyCode: code, spentMinor: amount);

void main() {
  group('Percentages.split always adds to 100', () {
    int sum(List<int> l) => l.fold(0, (a, b) => a + b);

    test('three equal thirds: 34, 33, 33 (not 99)', () {
      expect(Percentages.split([1, 1, 1]), [34, 33, 33]);
    });

    test('two equal halves', () {
      expect(Percentages.split([5, 5]), [50, 50]);
    });

    test('exact shares stay exact', () {
      expect(Percentages.split([1, 3]), [25, 75]);
      expect(Percentages.split([20, 30, 50]), [20, 30, 50]);
    });

    test('a single value is 100', () {
      expect(Percentages.split([777]), [100]);
    });

    test('the biggest fractions get the extra points', () {
      // 1/6, 1/6, 4/6 -> 16.67, 16.67, 66.67: floors 16+16+66 = 98, two
      // missing go to the two largest remainders (the two sixths).
      expect(Percentages.split([1, 1, 4]), [17, 17, 66]);
    });

    test('a tie goes to the earlier value, always the same way', () {
      expect(Percentages.split([1, 1, 1]), Percentages.split([1, 1, 1]));
      expect(Percentages.split([1, 1, 1, 1, 1, 1, 1]).first, 15);
    });

    test('zero total gives zeros, zero values give zero', () {
      expect(Percentages.split([0, 0]), [0, 0]);
      expect(Percentages.split([]), isEmpty);
      expect(Percentages.split([0, 10]), [0, 100]);
    });

    test('whatever the numbers, it adds to 100 and no share is far off', () {
      var seed = 7;
      int next() => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) % 100000;
      for (var round = 0; round < 300; round++) {
        final values = List.generate(1 + round % 9, (_) => next() + 1);
        final result = Percentages.split(values);
        expect(sum(result), 100, reason: '$values');
        final total = sum(values);
        for (var i = 0; i < values.length; i++) {
          final exact = values[i] * 100 / total;
          expect((result[i] - exact).abs(), lessThan(1), reason: '$values');
        }
      }
    });

    test('big money amounts do not overflow', () {
      final big = [999999999999, 999999999999, 999999999999];
      expect(sum(Percentages.split(big)), 100);
    });
  });

  group('the category chart', () {
    CategoryBreakdown of(List<CategorySpend> t, {String code = 'BDT'}) =>
        CategoryBreakdown.of(t, currencyCode: code);

    test('biggest first, with shares adding to 100 and the total', () {
      final b = of([
        spend('rent', 1200000),
        spend('food', 450000),
        spend('bus', 150000),
      ]);
      expect(b.slices.map((s) => s.categoryId), ['rent', 'food', 'bus']);
      expect(b.slices.map((s) => s.percent), [67, 25, 8]);
      expect(b.totalMinor, 1800000);
      expect(b.slices.fold(0, (a, s) => a + s.percent), 100);
    });

    test(
      'only the five biggest are shown one by one, the rest are "Other"',
      () {
        final b = of([for (var i = 1; i <= 8; i++) spend('c$i', i * 1000)]);
        expect(b.slices, hasLength(6));
        expect(b.slices.take(5).map((s) => s.categoryId), [
          'c8',
          'c7',
          'c6',
          'c5',
          'c4',
        ]);
        final other = b.slices.last;
        expect(other.isOther, isTrue);
        expect(other.categoryId, isNull);
        expect(other.amountMinor, 6000, reason: '1+2+3 thousand');
        expect(b.totalMinor, 36000);
        expect(b.slices.fold(0, (a, s) => a + s.percent), 100);
      },
    );

    test('exactly five categories need no "Other"', () {
      final b = of([for (var i = 1; i <= 5; i++) spend('c$i', 100)]);
      expect(b.slices, hasLength(5));
      expect(b.slices.any((s) => s.isOther), isFalse);
    });

    test('several rows for one category are added together', () {
      final b = of([spend('food', 100), spend('food', 250), spend('bus', 50)]);
      expect(b.slices.first.categoryId, 'food');
      expect(b.slices.first.amountMinor, 350);
    });

    test('other currencies and empty rows are left out', () {
      final b = of([
        spend('food', 100),
        spend('food', 999, code: 'USD'),
        spend('bus', 0),
      ]);
      expect(b.slices, hasLength(1));
      expect(b.totalMinor, 100);
    });

    test('nothing to show is empty', () {
      expect(of([]).isEmpty, isTrue);
      expect(of([]).totalMinor, 0);
      expect(of([spend('a', 5, code: 'USD')]).isEmpty, isTrue);
    });

    test('one category fills the whole chart', () {
      final b = of([spend('food', 123)]);
      expect(b.slices.single.percent, 100);
    });

    test('equal amounts come in a fixed order', () {
      final first = of([spend('b', 100), spend('a', 100), spend('c', 100)]);
      final second = of([spend('c', 100), spend('b', 100), spend('a', 100)]);
      expect(first.slices.map((s) => s.categoryId), ['a', 'b', 'c']);
      expect(second.slices.map((s) => s.categoryId), ['a', 'b', 'c']);
    });

    test('an expense without a category is its own slice, not lost', () {
      final b = of([spend(null, 400), spend('food', 600)]);
      expect(b.totalMinor, 1000);
      expect(b.slices.any((s) => s.categoryId == null && !s.isOther), isTrue);
    });
  });

  group('the change from last month', () {
    test('up and down, in whole percent toward zero', () {
      expect(ReportMath.changePercent(110, 100), 10);
      expect(ReportMath.changePercent(92, 100), -8);
      expect(ReportMath.changePercent(187, 100), 87);
      expect(ReportMath.changePercent(108, 100), 8);
      expect(
        ReportMath.changePercent(1087, 1000),
        8,
        reason: '8.7 toward zero',
      );
      expect(
        ReportMath.changePercent(913, 1000),
        -8,
        reason: '-8.7 toward zero',
      );
    });

    test('no change is zero', () {
      expect(ReportMath.changePercent(500, 500), 0);
    });

    test('nothing last month: no comparison (never a divide by zero)', () {
      expect(ReportMath.changePercent(500, 0), isNull);
      expect(ReportMath.changePercent(0, 0), isNull);
    });

    test('everything gone is minus 100', () {
      expect(ReportMath.changePercent(0, 800), -100);
    });
  });

  group('the saving rate', () {
    test('what part of the income was kept', () {
      expect(ReportMath.savingRate(income: 5000000, saved: 4510000), 90);
      expect(ReportMath.savingRate(income: 100, saved: 0), 0);
    });

    test('negative when more went out than came in', () {
      expect(ReportMath.savingRate(income: 100, saved: -50), -50);
    });

    test('no income: no rate', () {
      expect(ReportMath.savingRate(income: 0, saved: -300), isNull);
    });
  });

  group('the months of a chart', () {
    test('six months ending now, oldest first', () {
      final months = ReportMath.lastMonths(const CalendarMonth(2026, 12));
      expect(months.first, const CalendarMonth(2026, 7));
      expect(months.last, const CalendarMonth(2026, 12));
      expect(months, hasLength(6));
    });

    test('across a year change', () {
      final months = ReportMath.lastMonths(const CalendarMonth(2027, 2));
      expect(months.map((m) => m.toString()), [
        '2026-09',
        '2026-10',
        '2026-11',
        '2026-12',
        '2027-01',
        '2027-02',
      ]);
    });

    test('a month point works out what was saved', () {
      const p = MonthPoint(
        month: CalendarMonth(2026, 12),
        incomeMinor: 5000000,
        expenseMinor: 1842000,
      );
      expect(p.savedMinor, 3158000);
      const loss = MonthPoint(
        month: CalendarMonth(2026, 11),
        incomeMinor: 100,
        expenseMinor: 250,
      );
      expect(loss.savedMinor, -150);
    });
  });
}
