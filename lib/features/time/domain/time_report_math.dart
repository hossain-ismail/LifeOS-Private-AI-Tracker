import '../../../shared/time/user_clock.dart';
import '../../finance/domain/report_math.dart';
import 'time_entry.dart';
import 'time_rules.dart';

/// One day of the week chart: the minutes of each category, in the fixed
/// category order so the colours always stack the same way.
class DayBar {
  const DayBar(this.day, this.segments);

  final CalendarDay day;
  final List<({String categoryId, int minutes})> segments;

  int get total => segments.fold(0, (a, s) => a + s.minutes);
}

/// One topic inside a category.
class TopicTime {
  const TopicTime(this.topic, this.minutes);

  /// Empty for the lines with no topic.
  final String topic;
  final int minutes;
}

/// One category's part of the week.
class CategoryTime {
  const CategoryTime({
    required this.categoryId,
    required this.minutes,
    required this.percent,
    required this.topics,
  });

  final String categoryId;
  final int minutes;

  /// Share of the week in whole percent; all categories add up to 100.
  final int percent;

  /// Biggest first.
  final List<TopicTime> topics;
}

/// Everything the weekly report shows, worked out from the log lines.
class WeekReport {
  const WeekReport({
    required this.weekFirst,
    required this.days,
    required this.categories,
    required this.total,
    required this.previousTotal,
  });

  final CalendarDay weekFirst;

  /// Seven bars, the week's first day first.
  final List<DayBar> days;

  /// Biggest first; only categories with time in the week.
  final List<CategoryTime> categories;
  final int total;

  /// The week before, for the comparison.
  final int previousTotal;

  bool get isEmpty => total == 0;

  /// The change from the week before in whole percent (toward zero), or null
  /// when that week had nothing to compare with.
  int? get changePercent => ReportMath.changePercent(total, previousTotal);

  /// The day with the most time, or null when the week is empty. The earlier
  /// day wins a tie.
  DayBar? get busiestDay {
    DayBar? best;
    for (final d in days) {
      if (d.total > 0 && (best == null || d.total > best.total)) best = d;
    }
    return best;
  }

  /// [entries] may hold any days; the week [weekFirst] .. +6 and the week
  /// before it are picked out. [categoryOrder] is the category ids in the
  /// order bars stack.
  static WeekReport build(
    Iterable<TimeEntry> entries, {
    required CalendarDay weekFirst,
    required List<String> categoryOrder,
  }) {
    final last = weekFirst.addDays(6);
    final previousFirst = weekFirst.addDays(-7);
    final previousLast = weekFirst.addDays(-1);
    bool within(CalendarDay d, CalendarDay a, CalendarDay b) =>
        d.compareTo(a) >= 0 && d.compareTo(b) <= 0;

    final thisWeek = [
      for (final e in entries)
        if (within(e.day, weekFirst, last)) e,
    ];
    final previousTotal = [
      for (final e in entries)
        if (within(e.day, previousFirst, previousLast)) e.minutes,
    ].fold(0, (a, b) => a + b);

    // Order of stacking: the given order, then any unknown category after.
    final order = [
      ...categoryOrder,
      for (final e in thisWeek)
        if (!categoryOrder.contains(e.categoryId)) e.categoryId,
    ].toSet().toList();

    final days = <DayBar>[];
    for (var i = 0; i < 7; i++) {
      final day = weekFirst.addDays(i);
      final onDay = thisWeek.where((e) => e.day == day);
      days.add(
        DayBar(day, [
          for (final id in order)
            if (onDay.any((e) => e.categoryId == id))
              (
                categoryId: id,
                minutes: onDay
                    .where((e) => e.categoryId == id)
                    .fold(0, (a, e) => a + e.minutes),
              ),
        ]),
      );
    }

    final perCategory = <String, int>{};
    for (final e in thisWeek) {
      perCategory[e.categoryId] = (perCategory[e.categoryId] ?? 0) + e.minutes;
    }
    // Biggest first; equal ones keep the stacking order, so it is stable.
    final ranked = perCategory.keys.toList()
      ..sort((a, b) {
        final byTime = perCategory[b]!.compareTo(perCategory[a]!);
        return byTime != 0
            ? byTime
            : order.indexOf(a).compareTo(order.indexOf(b));
      });
    final percents = Percentages.split([
      for (final id in ranked) perCategory[id]!,
    ]);

    final categories = <CategoryTime>[
      for (var i = 0; i < ranked.length; i++)
        CategoryTime(
          categoryId: ranked[i],
          minutes: perCategory[ranked[i]]!,
          percent: percents[i],
          topics: _topics(thisWeek.where((e) => e.categoryId == ranked[i])),
        ),
    ];

    return WeekReport(
      weekFirst: weekFirst,
      days: days,
      categories: categories,
      total: perCategory.values.fold(0, (a, b) => a + b),
      previousTotal: previousTotal,
    );
  }

  /// The topics of one category, with the same topic in different capitals or
  /// spacing counted together, and all lines with no topic together. Biggest
  /// first; ties by name.
  static List<TopicTime> _topics(Iterable<TimeEntry> entries) {
    final minutes = <String, int>{};
    final shown = <String, String>{};
    for (final e in entries) {
      final key = TimeRules.key(e.topic);
      minutes[key] = (minutes[key] ?? 0) + e.minutes;
      shown.putIfAbsent(key, () => TimeRules.normalize(e.topic));
    }
    final list =
        [for (final k in minutes.keys) TopicTime(shown[k]!, minutes[k]!)]
          ..sort((a, b) {
            final byTime = b.minutes.compareTo(a.minutes);
            if (byTime != 0) return byTime;
            // Lines with no topic after named ones when equal, then by name.
            if (a.topic.isEmpty != b.topic.isEmpty)
              return a.topic.isEmpty ? 1 : -1;
            return TimeRules.key(a.topic).compareTo(TimeRules.key(b.topic));
          });
    return list;
  }
}
