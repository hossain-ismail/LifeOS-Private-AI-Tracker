import '../../../../shared/time/user_clock.dart';

/// What a usual month looks like for this user: what comes in and what is
/// left. Worked out by Dart from the records, never by the AI.
class UsualMonth {
  const UsualMonth({
    required this.incomeMinor,
    required this.savingMinor,
    required this.months,
  });

  /// The average income of the months used.
  final int incomeMinor;

  /// Average income minus average spending. Zero or less when the user
  /// spends all they earn.
  final int savingMinor;

  /// How many months the average comes from (1 to 3).
  final int months;

  /// How many complete months back we look.
  static const int lookBack = 3;

  /// Uses up to the last [lookBack] complete months that have income. With
  /// none, this month so far (only if it has income). Null with no income
  /// on record: then nothing can be said about a usual month.
  static UsualMonth? of(
    List<({CalendarDay day, int incomeMinor, int expenseMinor})> records,
    CalendarDay today,
  ) {
    final income = <int, int>{};
    final expense = <int, int>{};
    int key(CalendarDay d) => d.year * 12 + d.month;
    for (final r in records) {
      if (r.day.compareTo(today) > 0) continue;
      income[key(r.day)] = (income[key(r.day)] ?? 0) + r.incomeMinor;
      expense[key(r.day)] = (expense[key(r.day)] ?? 0) + r.expenseMinor;
    }
    final thisMonth = key(today);
    var used = [
      for (var k = thisMonth - 1; k >= thisMonth - lookBack; k--)
        if ((income[k] ?? 0) > 0) k,
    ];
    if (used.isEmpty && (income[thisMonth] ?? 0) > 0) used = [thisMonth];
    if (used.isEmpty) return null;
    var in_ = 0;
    var out = 0;
    for (final k in used) {
      in_ += income[k] ?? 0;
      out += expense[k] ?? 0;
    }
    final n = used.length;
    return UsualMonth(
      incomeMinor: (in_ / n).round(),
      savingMinor: ((in_ - out) / n).round(),
      months: n,
    );
  }
}
