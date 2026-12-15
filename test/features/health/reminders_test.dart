import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/reminders.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13);

Medicine med(
  String id, {
  List<int> times = const [480, 1260],
  bool remind = true,
  CalendarDay? end,
  CalendarDay start = today,
}) => Medicine(
  id: id,
  name: 'Med $id',
  dose: '1',
  times: times,
  food: FoodRelation.any,
  startDay: start,
  endDay: end,
  remind: remind,
);

List<Reminder> plan(List<Medicine> ms) => ReminderPlan.build(
  ms,
  today,
  title: () => 'Time for your medicine',
  body: (m) => m.name,
);

void main() {
  test('one reminder for every time of every medicine', () {
    final r = plan([
      med('a'),
      med('b', times: const [780]),
    ]);
    expect(r.map((x) => x.minutesOfDay), [480, 1260, 780]);
    expect(r.map((x) => x.body), ['Med a', 'Med a', 'Med b']);
    expect(r.every((x) => x.title == 'Time for your medicine'), isTrue);
  });

  test('a medicine with reminders off has none', () {
    expect(plan([med('a', remind: false)]), isEmpty);
  });

  test('one that ended before today has none; its last day still does', () {
    expect(
      plan([med('a', end: today.addDays(-1), start: today.addDays(-9))]),
      isEmpty,
    );
    expect(plan([med('a', end: today)]), hasLength(2));
  });

  test(
    'one that starts later is already planned (it repeats daily from now)',
    () {
      // The daily reminder is set now; the screen only lists doses from the
      // first day, so a start in the future still gets its reminder planned.
      expect(plan([med('a', start: today.addDays(3))]), hasLength(2));
    },
  );

  test('the number for a medicine and time is the same every run', () {
    expect(ReminderPlan.idFor('abc', 480), ReminderPlan.idFor('abc', 480));
    // A fixed value, so a change to the formula (which would orphan planned
    // reminders after an update) is noticed.
    expect(ReminderPlan.idFor('abc', 480), 503075869);
  });

  test('different medicines or times get different numbers', () {
    final ids = {
      for (final id in ['a', 'b', 'c', 'd'])
        for (final t in [0, 480, 1260, 1439]) ReminderPlan.idFor(id, t),
    };
    expect(ids, hasLength(16));
  });

  test('the number always fits a notification id', () {
    for (var i = 0; i < 500; i++) {
      final id = ReminderPlan.idFor(
        'medicine-$i-with-a-long-uuid-like-name',
        i % 1440,
      );
      expect(id, greaterThanOrEqualTo(0));
      expect(id, lessThan(0x40000000));
    }
  });

  test(
    'equal reminders compare equal, so an unchanged plan can be skipped',
    () {
      final a = plan([med('a')]);
      final b = plan([med('a')]);
      expect(a, equals(b));
      expect(
        a,
        isNot(
          equals(
            plan([
              med('a', times: const [481, 1260]),
            ]),
          ),
        ),
      );
    },
  );
}
