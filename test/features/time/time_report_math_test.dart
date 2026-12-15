import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/time/domain/duration_parser.dart';
import 'package:lifeos/features/time/domain/learning_goal.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/features/time/domain/time_report_math.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../finance/fakes.dart';

// A week starting on Saturday 12 December 2026: 12 .. 18 December.
const first = CalendarDay(2026, 12, 12);
const order = ['learning', 'coding', 'work', 'other'];

TimeEntry entry(
  int dayOffset,
  String category,
  int minutes, {
  String topic = '',
  String id = '',
}) => TimeEntry(
  id: id.isEmpty ? '$dayOffset$category$topic$minutes' : id,
  categoryId: category,
  topic: topic,
  minutes: minutes,
  day: first.addDays(dayOffset),
  note: null,
);

WeekReport report(List<TimeEntry> entries) =>
    WeekReport.build(entries, weekFirst: first, categoryOrder: order);

void main() {
  group('an empty week', () {
    final r = report(const []);
    test('has seven empty days and nothing else', () {
      expect(r.isEmpty, isTrue);
      expect(r.total, 0);
      expect(r.days, hasLength(7));
      expect(r.days.map((d) => d.day), [
        for (var i = 0; i < 7; i++) first.addDays(i),
      ]);
      expect(r.days.every((d) => d.total == 0 && d.segments.isEmpty), isTrue);
      expect(r.categories, isEmpty);
      expect(r.busiestDay, isNull);
      expect(r.changePercent, isNull);
    });
  });

  group('days', () {
    test('minutes add up per day and per category, in stacking order', () {
      final r = report([
        entry(0, 'coding', 30),
        entry(0, 'learning', 60, topic: 'Kotlin'),
        entry(0, 'learning', 45, topic: 'Flutter'),
        entry(3, 'work', 120),
      ]);
      final d0 = r.days[0];
      expect(d0.total, 135);
      // Stacking order is the given order, not the order the lines came in.
      expect(d0.segments.map((s) => s.categoryId), ['learning', 'coding']);
      expect(d0.segments.map((s) => s.minutes), [105, 30]);
      expect(r.days[3].segments.single.minutes, 120);
      expect(r.days[1].total, 0);
    });

    test('only the seven days of the week count', () {
      final r = report([
        entry(-1, 'learning', 100), // the day before: last week
        entry(0, 'learning', 10),
        entry(6, 'learning', 20),
        entry(7, 'learning', 1000), // the day after: next week
      ]);
      expect(r.total, 30);
      expect(r.days[0].total, 10);
      expect(r.days[6].total, 20);
    });

    test('a category that is not in the order list still shows, last', () {
      final r = report([entry(0, 'zzz', 10), entry(0, 'learning', 20)]);
      expect(r.days[0].segments.map((s) => s.categoryId), ['learning', 'zzz']);
      expect(r.total, 30);
    });

    test('the busiest day; the earlier one wins a tie', () {
      final r = report([
        entry(2, 'learning', 50),
        entry(4, 'learning', 90),
        entry(5, 'coding', 90),
      ]);
      expect(r.busiestDay!.day, first.addDays(4));
    });
  });

  group('categories', () {
    final r = report([
      entry(0, 'learning', 180, topic: 'Kotlin'),
      entry(1, 'learning', 120, topic: 'kotlin'),
      entry(1, 'learning', 60, topic: 'Flutter'),
      entry(2, 'coding', 90),
      entry(3, 'work', 90),
    ]);

    test('biggest first; equal ones in the stacking order', () {
      expect(r.categories.map((c) => c.categoryId), [
        'learning',
        'coding',
        'work',
      ]);
      expect(r.categories.map((c) => c.minutes), [360, 90, 90]);
      expect(r.total, 540);
    });

    test('percentages add up to exactly 100', () {
      expect(r.categories.map((c) => c.percent).reduce((a, b) => a + b), 100);
      expect(r.categories.first.percent, 67); // 66.7
    });

    test('a third each is 34 + 33 + 33, never 99', () {
      final third = report([
        entry(0, 'learning', 10),
        entry(0, 'coding', 10),
        entry(0, 'work', 10),
      ]);
      expect(third.categories.map((c) => c.percent), [34, 33, 33]);
    });

    test('topics: same spelling ignoring capitals are one, biggest first', () {
      final topics = r.categories.first.topics;
      expect(topics.map((t) => t.topic), ['Kotlin', 'Flutter']);
      expect(topics.map((t) => t.minutes), [300, 60]);
    });

    test(
      'lines with no topic are gathered, shown after named ones on a tie',
      () {
        final t = report([
          entry(0, 'learning', 30),
          entry(1, 'learning', 30),
          entry(2, 'learning', 30, topic: 'Dart'),
          entry(3, 'learning', 5, topic: ''),
        ]).categories.single.topics;
        expect(t.map((x) => x.topic), ['', 'Dart']);
        expect(t.map((x) => x.minutes), [65, 30]);
        final tie = report([
          entry(0, 'learning', 30),
          entry(1, 'learning', 30, topic: 'Dart'),
        ]).categories.single.topics;
        expect(tie.map((x) => x.topic), ['Dart', '']);
      },
    );

    test('the topic totals add up to the category', () {
      for (final c in r.categories) {
        expect(c.topics.fold<int>(0, (a, t) => a + t.minutes), c.minutes);
      }
    });
  });

  group('against last week', () {
    test('the percent change, toward zero', () {
      final r = report([entry(0, 'learning', 130), entry(-3, 'learning', 100)]);
      expect(r.previousTotal, 100);
      expect(r.changePercent, 30);
      final down = report([entry(0, 'learning', 60), entry(-1, 'coding', 100)]);
      expect(down.changePercent, -40);
      final same = report([
        entry(0, 'learning', 100),
        entry(-7, 'coding', 100),
      ]);
      expect(same.changePercent, 0);
    });

    test('only the week just before counts, not older ones', () {
      final r = report([
        entry(0, 'learning', 100),
        entry(-8, 'learning', 5000), // two weeks back
      ]);
      expect(r.previousTotal, 0);
      expect(r.changePercent, isNull, reason: 'nothing to compare with');
    });
  });

  group('the weekly goal', () {
    test('progress', () {
      const half = GoalProgress(goalMinutes: 600, doneMinutes: 300);
      expect(half.percent, 50);
      expect(half.fraction, 0.5);
      expect(half.remainingMinutes, 300);
      expect(half.met, isFalse);
    });

    test('percent rounds down; 99.9% is not "done"', () {
      const almost = GoalProgress(goalMinutes: 1000, doneMinutes: 999);
      expect(almost.percent, 99);
      expect(almost.met, isFalse);
      expect(almost.remainingMinutes, 1);
    });

    test('reaching it, and passing it', () {
      const met = GoalProgress(goalMinutes: 600, doneMinutes: 600);
      expect(met.met, isTrue);
      expect(met.percent, 100);
      expect(met.remainingMinutes, 0);
      const over = GoalProgress(goalMinutes: 600, doneMinutes: 900);
      expect(over.percent, 150, reason: 'shown as it is');
      expect(over.fraction, 1.0, reason: 'but the bar is never over full');
      expect(over.remainingMinutes, 0);
    });

    test('nothing done yet', () {
      const none = GoalProgress(goalMinutes: 600, doneMinutes: 0);
      expect(none.percent, 0);
      expect(none.fraction, 0);
      expect(none.met, isFalse);
    });

    test('the saved text', () {
      expect(LearningGoal.parse('600'), 600);
      expect(LearningGoal.parse(null), isNull);
      expect(LearningGoal.parse('0'), isNull, reason: '0 means no goal');
      expect(LearningGoal.parse('-5'), isNull);
      expect(LearningGoal.parse('abc'), isNull);
      expect(LearningGoal.parse('10081'), isNull);
      expect(LearningGoal.parse('10080'), 10080);
      expect(LearningGoal.parse('1'), 1);
    });

    test('what may be set', () {
      expect(LearningGoal.problem(0), GoalError.tooShort);
      expect(LearningGoal.problem(1), isNull);
      expect(LearningGoal.problem(10080), isNull);
      expect(LearningGoal.problem(10081), GoalError.tooLong);
    });

    test('saving and removing, against the settings store', () async {
      final settings = FakeSettingsRepository();
      final set = SetLearningGoal(settings);
      final watch = WatchLearningGoal(settings);
      expect(await watch().first, isNull);
      await set(600);
      expect(await watch().first, 600);
      await set(null);
      expect(await watch().first, isNull);
      expect(settings.values[LearningGoal.settingKey], '0');
    });

    test('a goal that cannot be is refused and nothing is saved', () async {
      final settings = FakeSettingsRepository();
      final set = SetLearningGoal(settings);
      await expectLater(
        set(0),
        throwsA(
          isA<GoalException>().having((e) => e.error, 'e', GoalError.tooShort),
        ),
      );
      await expectLater(
        set(10081),
        throwsA(
          isA<GoalException>().having((e) => e.error, 'e', GoalError.tooLong),
        ),
      );
      expect(settings.values, isEmpty);
    });

    test('a weekly goal may be longer than a day; a log line may not', () {
      expect(DurationParser.parse('40h').error, DurationError.tooLong);
      expect(DurationParser.parse('40h', maxMinutes: 10080).minutes, 2400);
      expect(
        DurationParser.parse('169h', maxMinutes: 10080).error,
        DurationError.tooLong,
      );
      expect(DurationParser.parse('168h', maxMinutes: 10080).minutes, 10080);
    });
  });
}
