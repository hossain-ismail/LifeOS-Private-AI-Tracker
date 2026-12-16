import '../../time/domain/time_entry.dart';

/// The one sentence at the top of Home.
enum HomeHeadline {
  /// Nothing has been recorded yet.
  empty,

  /// Spending has passed the budget.
  overBudget,

  /// Within the budget now, but the usual pace would pass it.
  mayGoOver,
  withinBudget,

  /// No budget, and nothing spent today.
  nothingSpent,

  /// Nothing in particular to say.
  yourDay,
}

/// What Home says. Pure: the code decides, the words only describe.
abstract class HomeBrief {
  /// [budgetMinor] and [budgetSpentMinor] are those of the budget being shown.
  /// [projectedMinor] is this month's likely total, and is only given when the
  /// budget is a monthly one.
  static HomeHeadline headline({
    required bool money,
    required bool anyRecords,
    required int spentTodayMinor,
    int? budgetMinor,
    int budgetSpentMinor = 0,
    int? projectedMinor,
  }) {
    if (!anyRecords) return HomeHeadline.empty;
    if (!money) return HomeHeadline.yourDay;
    if (budgetMinor != null) {
      if (budgetSpentMinor > budgetMinor) return HomeHeadline.overBudget;
      if (projectedMinor != null && projectedMinor > budgetMinor) {
        return HomeHeadline.mayGoOver;
      }
      return HomeHeadline.withinBudget;
    }
    return spentTodayMinor == 0
        ? HomeHeadline.nothingSpent
        : HomeHeadline.yourDay;
  }

  /// The activities with the most time, the longest first.
  static List<({String categoryId, int minutes})> topActivities(
    Iterable<TimeEntry> entries, {
    int limit = 2,
  }) {
    final totals = <String, int>{};
    for (final e in entries) {
      totals[e.categoryId] = (totals[e.categoryId] ?? 0) + e.minutes;
    }
    final sorted = [
      for (final e in totals.entries) (categoryId: e.key, minutes: e.value),
    ]..sort((a, b) => b.minutes.compareTo(a.minutes));
    return sorted.take(limit).toList();
  }
}
