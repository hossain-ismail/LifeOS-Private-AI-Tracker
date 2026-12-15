import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/features/time/domain/time_rules.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13);

TimeEntry entry(
  String id,
  int minutes, {
  String cat = 'c1',
  String topic = 'Kotlin',
}) => TimeEntry(
  id: id,
  categoryId: cat,
  topic: topic,
  minutes: minutes,
  day: today,
  note: null,
);

TimeEntryDraft draft({
  int minutes = 60,
  String topic = 'Kotlin',
  CalendarDay day = today,
  String? note,
}) => TimeEntryDraft(
  categoryId: 'c1',
  topic: topic,
  minutes: minutes,
  day: day,
  note: note,
);

void main() {
  group('duration', () {
    test('1 to 1440 minutes', () {
      expect(TimeRules.durationProblem(1), isNull);
      expect(TimeRules.durationProblem(1440), isNull);
      expect(TimeRules.durationProblem(0), TimeError.durationInvalid);
      expect(TimeRules.durationProblem(-5), TimeError.durationInvalid);
      expect(TimeRules.durationProblem(1441), TimeError.durationTooLong);
    });
  });

  group('topic, name and note lengths', () {
    test('topic up to 40 characters, and none is fine', () {
      expect(TimeRules.topicProblem(''), isNull);
      expect(TimeRules.topicProblem('a' * 40), isNull);
      expect(TimeRules.topicProblem('a' * 41), TimeError.topicTooLong);
      // Spaces around do not count.
      expect(TimeRules.topicProblem('  ${'a' * 40}  '), isNull);
    });

    test('Bengali conjuncts count as one character each', () {
      expect(TimeRules.topicProblem('ক্ষ' * 40), isNull);
      expect(TimeRules.topicProblem('ক্ষ' * 41), TimeError.topicTooLong);
    });

    test('category name: required, up to 30', () {
      expect(TimeRules.nameProblem('  '), TimeError.nameEmpty);
      expect(TimeRules.nameProblem('Gym'), isNull);
      expect(TimeRules.nameProblem('a' * 30), isNull);
      expect(TimeRules.nameProblem('a' * 31), TimeError.nameTooLong);
    });

    test('note up to 200', () {
      expect(TimeRules.noteProblem(null), isNull);
      expect(TimeRules.noteProblem('a' * 200), isNull);
      expect(TimeRules.noteProblem('a' * 201), TimeError.noteTooLong);
    });
  });

  group('normalising', () {
    test('trim and collapse spaces; keys ignore capitals', () {
      expect(TimeRules.normalize('  Flutter   state  '), 'Flutter state');
      expect(TimeRules.key(' FLUTTER  State '), 'flutter state');
    });
  });

  group('a whole draft', () {
    test('a good one has no problem', () {
      expect(TimeRules.draftProblem(draft(), today), isNull);
    });

    test('the past is allowed, the future is not', () {
      expect(
        TimeRules.draftProblem(draft(day: today.addDays(-30)), today),
        isNull,
      );
      expect(
        TimeRules.draftProblem(draft(day: today.addDays(1)), today),
        TimeError.futureDate,
      );
    });

    test('the first problem wins: duration, topic, note, date', () {
      expect(
        TimeRules.draftProblem(
          draft(minutes: 0, topic: 'a' * 50, day: today.addDays(1)),
          today,
        ),
        TimeError.durationInvalid,
      );
      expect(
        TimeRules.draftProblem(draft(topic: 'a' * 50, note: 'x' * 300), today),
        TimeError.topicTooLong,
      );
      expect(
        TimeRules.draftProblem(
          draft(note: 'x' * 300, day: today.addDays(1)),
          today,
        ),
        TimeError.noteTooLong,
      );
    });
  });

  group('the day total', () {
    final list = [entry('a', 120), entry('b', 60), entry('c', 30)];

    test('sums everything, or everything but the one being changed', () {
      expect(TimeRules.dayTotal(list), 210);
      expect(TimeRules.dayTotal(list, except: 'b'), 150);
      expect(TimeRules.dayTotal(const []), 0);
    });

    test('over 24 hours only when it is really more', () {
      expect(TimeRules.exceedsDay(1380, 60), isFalse); // exactly 24h
      expect(TimeRules.exceedsDay(1380, 61), isTrue);
      expect(TimeRules.exceedsDay(0, 1440), isFalse);
      expect(TimeRules.exceedsDay(1, 1440), isTrue);
    });
  });

  group('the same topic on a day', () {
    final list = [
      entry('a', 60, topic: 'Kotlin'),
      entry('b', 30, topic: 'Flutter'),
      entry('c', 45, cat: 'c2', topic: 'Kotlin'),
    ];

    test('same category and topic, capitals and spaces ignored', () {
      expect(
        TimeRules.sameTopic(list, categoryId: 'c1', topic: ' kotlin ')?.id,
        'a',
      );
      expect(
        TimeRules.sameTopic(list, categoryId: 'c2', topic: 'KOTLIN')?.id,
        'c',
      );
    });

    test('a different category or topic is not the same', () {
      expect(
        TimeRules.sameTopic(list, categoryId: 'c3', topic: 'Kotlin'),
        isNull,
      );
      expect(
        TimeRules.sameTopic(list, categoryId: 'c1', topic: 'Dart'),
        isNull,
      );
    });

    test('no topic never matches (many untitled lines are fine)', () {
      final blank = [entry('x', 10, topic: '')];
      expect(TimeRules.sameTopic(blank, categoryId: 'c1', topic: ''), isNull);
      expect(TimeRules.sameTopic(blank, categoryId: 'c1', topic: '  '), isNull);
    });

    test('the entry being changed does not match itself', () {
      expect(
        TimeRules.sameTopic(
          list,
          categoryId: 'c1',
          topic: 'Kotlin',
          except: 'a',
        ),
        isNull,
      );
    });
  });
}
