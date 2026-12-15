import '../../../shared/time/user_clock.dart';
import 'transaction.dart';

/// Whole-number percentages that add up to exactly 100.
abstract class Percentages {
  /// The share of each value in the total, in whole percent, by the "largest
  /// remainder" method: everyone gets the whole part of their share, and the
  /// few percent still missing go to the shares with the biggest fractions.
  /// (Plain rounding of 1/3, 1/3, 1/3 gives 33+33+33 = 99.) A total of zero
  /// gives all zeros. Ties go to the earlier value, so the answer is stable.
  static List<int> split(List<int> values) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return List.filled(values.length, 0);

    final whole = [for (final v in values) v * 100 ~/ total];
    final remainder = [for (final v in values) v * 100 % total];
    var missing = 100 - whole.fold<int>(0, (a, b) => a + b);

    final order = List.generate(values.length, (i) => i)
      ..sort((a, b) {
        final byRemainder = remainder[b].compareTo(remainder[a]);
        return byRemainder != 0 ? byRemainder : a.compareTo(b);
      });
    for (final i in order) {
      if (missing == 0) break;
      whole[i]++;
      missing--;
    }
    return whole;
  }
}

/// One part of a category chart.
class CategorySlice {
  const CategorySlice({
    required this.categoryId,
    required this.amountMinor,
    required this.percent,
    required this.isOther,
  });

  /// Null for the "Other" slice that gathers the small categories.
  final String? categoryId;
  final int amountMinor;
  final int percent;
  final bool isOther;
}

/// What a category chart shows: the biggest categories one by one, the rest
/// together as "Other".
class CategoryBreakdown {
  const CategoryBreakdown({required this.slices, required this.totalMinor});

  final List<CategorySlice> slices;
  final int totalMinor;

  bool get isEmpty => slices.isEmpty;

  /// How many categories get their own slice before the rest are gathered.
  static const int topCount = 5;

  /// Builds the slices for one currency from per-category totals. Several
  /// rows for the same category are added together; empty ones are dropped.
  static CategoryBreakdown of(
    List<CategorySpend> totals, {
    required String currencyCode,
    int top = topCount,
  }) {
    final byCategory = <String?, int>{};
    for (final t in totals) {
      if (t.currencyCode != currencyCode || t.spentMinor <= 0) continue;
      byCategory[t.categoryId] = (byCategory[t.categoryId] ?? 0) + t.spentMinor;
    }
    if (byCategory.isEmpty) {
      return const CategoryBreakdown(slices: [], totalMinor: 0);
    }

    // Biggest first; equal amounts keep a fixed order by category id.
    final entries = byCategory.entries.toList()
      ..sort((a, b) {
        final byAmount = b.value.compareTo(a.value);
        return byAmount != 0 ? byAmount : (a.key ?? '').compareTo(b.key ?? '');
      });

    final shown = entries.take(top).toList();
    final rest = entries.skip(top).fold<int>(0, (a, e) => a + e.value);
    final amounts = [for (final e in shown) e.value, if (rest > 0) rest];
    final percents = Percentages.split(amounts);

    return CategoryBreakdown(
      totalMinor: amounts.fold<int>(0, (a, b) => a + b),
      slices: [
        for (var i = 0; i < shown.length; i++)
          CategorySlice(
            categoryId: shown[i].key,
            amountMinor: shown[i].value,
            percent: percents[i],
            isOther: false,
          ),
        if (rest > 0)
          CategorySlice(
            categoryId: null,
            amountMinor: rest,
            percent: percents.last,
            isOther: true,
          ),
      ],
    );
  }
}

/// One month of money in and out, for one currency.
class MonthPoint {
  const MonthPoint({
    required this.month,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final CalendarMonth month;
  final int incomeMinor;
  final int expenseMinor;

  /// Income minus spending. Negative when more went out than came in.
  int get savedMinor => incomeMinor - expenseMinor;
}

abstract class ReportMath {
  /// The last [count] months up to and including [last], oldest first.
  static List<CalendarMonth> lastMonths(CalendarMonth last, {int count = 6}) =>
      [for (var i = count - 1; i >= 0; i--) last.addMonths(-i)];

  /// The change from [previous] to [current] in whole percent, rounded toward
  /// zero (8.7% up is 8). Null when there is no earlier amount to compare.
  static int? changePercent(int current, int previous) {
    if (previous <= 0) return null;
    return (current - previous) * 100 ~/ previous;
  }

  /// How much of the income was kept, in whole percent (rounded toward zero;
  /// negative when more was spent than earned). Null when nothing came in.
  static int? savingRate({required int income, required int saved}) {
    if (income <= 0) return null;
    return saved * 100 ~/ income;
  }
}
