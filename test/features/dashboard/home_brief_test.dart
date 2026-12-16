import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/dashboard/domain/home_brief.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

void main() {
  HomeHeadline say({
    bool money = true,
    bool any = true,
    int today = 100,
    int? budget,
    int spent = 0,
    int? projected,
  }) => HomeBrief.headline(
    money: money,
    anyRecords: any,
    spentTodayMinor: today,
    budgetMinor: budget,
    budgetSpentMinor: spent,
    projectedMinor: projected,
  );

  test('the headline', () {
    expect(say(any: false, budget: 1, spent: 2), HomeHeadline.empty);
    expect(say(money: false, budget: 1, spent: 2), HomeHeadline.yourDay);
    expect(say(budget: 100, spent: 101), HomeHeadline.overBudget);
    expect(say(budget: 100, spent: 100), HomeHeadline.withinBudget);
    expect(say(budget: 100, spent: 50, projected: 101), HomeHeadline.mayGoOver);
    expect(
      say(budget: 100, spent: 50, projected: 100),
      HomeHeadline.withinBudget,
    );
    expect(say(today: 0), HomeHeadline.nothingSpent);
    expect(say(), HomeHeadline.yourDay);
  });

  test('the longest activities first', () {
    TimeEntry e(String cat, int minutes) => TimeEntry(
      id: '$cat$minutes',
      categoryId: cat,
      topic: '',
      minutes: minutes,
      day: const CalendarDay(2026, 12, 13),
      note: null,
    );
    final top = HomeBrief.topActivities([
      e('a', 30),
      e('b', 60),
      e('c', 10),
      e('a', 45),
    ]);
    expect(
      [for (final t in top) (t.categoryId, t.minutes)],
      [('a', 75), ('b', 60)],
    );
    expect(HomeBrief.topActivities(const []), isEmpty);
  });
}
