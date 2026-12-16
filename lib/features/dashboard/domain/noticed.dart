import '../../../shared/time/user_clock.dart';

/// One expense, on the user's calendar.
typedef CategorySpendOn = ({
  CalendarDay day,
  String categoryId,
  int amountMinor,
});

/// A category that costs clearly more, or less, than in the same days of last
/// week.
class CategoryChange {
  const CategoryChange({
    required this.categoryId,
    required this.nowMinor,
    required this.beforeMinor,
  });

  final String categoryId;
  final int nowMinor;
  final int beforeMinor;

  bool get up => nowMinor > beforeMinor;
}

/// Spending on the days after short nights, against the other days.
class SleepSpending {
  const SleepSpending({
    required this.shortDays,
    required this.afterShortMinor,
    required this.otherMinor,
  });

  final int shortDays;

  /// Average spent on a day after a short night, and on the other days.
  final int afterShortMinor;
  final int otherMinor;
}

/// Patterns in the user's own records that are worth pointing out. Pure, and
/// careful: with too few records it says nothing.
abstract class Noticed {
  /// Days of this week that must have passed before it is compared.
  static const minWeekDays = 3;

  /// Payments a category needs, both weeks together.
  static const minPayments = 3;

  /// A change smaller than this many percent of the earlier amount is ordinary.
  static const minChangePercent = 25;

  static const sleepWindowDays = 60;
  static const shortNightMinutes = 6 * 60;

  /// Days needed on each side before sleep and spending are compared.
  static const minNights = 5;

  /// The category whose spending moved most since the same days last week.
  /// [weekStart] is the first day of the week that holds [today].
  static CategoryChange? categoryChange(
    Iterable<CategorySpendOn> spends, {
    required CalendarDay weekStart,
    required CalendarDay today,
  }) {
    var days = 1;
    while (days < 7 && weekStart.addDays(days).compareTo(today) <= 0) {
      days++;
    }
    if (days < minWeekDays) return null;

    final beforeStart = weekStart.addDays(-7);
    final beforeEnd = beforeStart.addDays(days - 1);
    final now = <String, int>{};
    final before = <String, int>{};
    final payments = <String, int>{};
    for (final s in spends) {
      final Map<String, int> side;
      if (s.day.compareTo(weekStart) >= 0 && s.day.compareTo(today) <= 0) {
        side = now;
      } else if (s.day.compareTo(beforeStart) >= 0 &&
          s.day.compareTo(beforeEnd) <= 0) {
        side = before;
      } else {
        continue;
      }
      side[s.categoryId] = (side[s.categoryId] ?? 0) + s.amountMinor;
      payments[s.categoryId] = (payments[s.categoryId] ?? 0) + 1;
    }

    CategoryChange? best;
    var bestGap = 0;
    for (final id in now.keys) {
      final a = now[id]!;
      final b = before[id];
      if (b == null || payments[id]! < minPayments) continue;
      final gap = (a - b).abs();
      if (gap * 100 < b * minChangePercent || gap <= bestGap) continue;
      bestGap = gap;
      best = CategoryChange(categoryId: id, nowMinor: a, beforeMinor: b);
    }
    return best;
  }

  /// Whether the days after short nights cost clearly more. [nights] is the
  /// minutes slept on the night that ended on each day; [spentOn] what each
  /// day cost. Only days before [today] with a recorded night count, and only
  /// from the first day anything was spent.
  static SleepSpending? sleepSpending({
    required Map<CalendarDay, int> nights,
    required Map<CalendarDay, int> spentOn,
    required CalendarDay today,
  }) {
    if (spentOn.isEmpty) return null;
    final first = spentOn.keys.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final from = today.addDays(-sleepWindowDays);
    final short = <int>[];
    final other = <int>[];
    for (final night in nights.entries) {
      final day = night.key;
      if (day.compareTo(today) >= 0 ||
          day.compareTo(from) < 0 ||
          day.compareTo(first) < 0) {
        continue;
      }
      (night.value < shortNightMinutes ? short : other).add(spentOn[day] ?? 0);
    }
    if (short.length < minNights || other.length < minNights) return null;

    int sum(List<int> v) => v.fold(0, (a, b) => a + b);
    final otherMean = sum(other) / other.length;
    bool clearlyMore(double mean) =>
        mean > 0 && mean * 100 >= otherMean * (100 + minChangePercent);
    // One large purchase must not make a pattern by itself.
    final sorted = [...short]..sort();
    final withoutLargest = sorted.sublist(0, sorted.length - 1);
    if (!clearlyMore(sum(withoutLargest) / withoutLargest.length)) return null;

    return SleepSpending(
      shortDays: short.length,
      afterShortMinor: (sum(short) / short.length).round(),
      otherMinor: otherMean.round(),
    );
  }
}
