import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/medicine_rules.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13);

Medicine med({
  String id = 'm1',
  String name = 'Napa',
  List<int> times = const [480, 1260],
  CalendarDay start = today,
  CalendarDay? end,
}) => Medicine(
  id: id,
  name: name,
  dose: '1 tablet',
  times: times,
  food: FoodRelation.after,
  startDay: start,
  endDay: end,
  remind: true,
);

MedicineDraft draft({
  String name = 'Napa',
  String dose = '1 tablet',
  List<int> times = const [480],
  CalendarDay? end,
}) => MedicineDraft(
  name: name,
  dose: dose,
  times: times,
  food: FoodRelation.any,
  startDay: today,
  endDay: end,
);

void main() {
  group('what a medicine must have', () {
    test(
      'a good one is fine',
      () => expect(MedicineRules.problem(draft()), isNull),
    );

    test('a name of up to 40 characters', () {
      expect(MedicineRules.problem(draft(name: '  ')), MedicineError.nameEmpty);
      expect(MedicineRules.problem(draft(name: 'a' * 40)), isNull);
      expect(
        MedicineRules.problem(draft(name: 'a' * 41)),
        MedicineError.nameTooLong,
      );
    });

    test('a dose up to 30, and none is fine', () {
      expect(MedicineRules.problem(draft(dose: '')), isNull);
      expect(MedicineRules.problem(draft(dose: 'a' * 30)), isNull);
      expect(
        MedicineRules.problem(draft(dose: 'a' * 31)),
        MedicineError.doseTooLong,
      );
    });

    test('one to six different times, each a real time of day', () {
      expect(
        MedicineRules.problem(draft(times: const [])),
        MedicineError.noTimes,
      );
      expect(
        MedicineRules.problem(draft(times: const [1, 2, 3, 4, 5, 6])),
        isNull,
      );
      expect(
        MedicineRules.problem(draft(times: const [1, 2, 3, 4, 5, 6, 7])),
        MedicineError.tooManyTimes,
      );
      expect(MedicineRules.problem(draft(times: const [0, 1439])), isNull);
      expect(
        MedicineRules.problem(draft(times: const [-1])),
        MedicineError.timeInvalid,
      );
      expect(
        MedicineRules.problem(draft(times: const [1440])),
        MedicineError.timeInvalid,
      );
    });

    test('the same time twice counts once', () {
      expect(
        MedicineRules.problem(
          draft(times: const [480, 480, 480, 480, 480, 480, 480]),
        ),
        isNull,
      );
      expect(MedicineRules.tidyTimes(const [900, 480, 900]), [480, 900]);
    });

    test('the last day cannot be before the first', () {
      expect(MedicineRules.problem(draft(end: today)), isNull);
      expect(
        MedicineRules.problem(draft(end: today.addDays(-1))),
        MedicineError.endBeforeStart,
      );
    });
  });

  group('days a medicine is taken', () {
    test('from the first day, to the last day included', () {
      final m = med(start: today, end: today.addDays(2));
      expect(m.isActiveOn(today.addDays(-1)), isFalse);
      expect(m.isActiveOn(today), isTrue);
      expect(m.isActiveOn(today.addDays(2)), isTrue);
      expect(m.isActiveOn(today.addDays(3)), isFalse);
    });

    test('without a last day it goes on', () {
      expect(med().isActiveOn(today.addDays(5000)), isTrue);
    });
  });

  group('the doses of a day', () {
    test('every time of every active medicine, earliest first', () {
      final doses = MedicineRules.dosesOn([
        med(id: 'a', name: 'Napa', times: const [1260, 480]),
        med(id: 'b', name: 'Antacid', times: const [480, 780]),
        med(id: 'c', name: 'Ended', end: today.addDays(-1)),
        med(id: 'd', name: 'Later', start: today.addDays(1)),
      ], today);
      expect(
        [for (final d in doses) '${d.medicine.name}@${d.slot}'],
        ['Antacid@480', 'Napa@480', 'Antacid@780', 'Napa@1260'],
      );
    });

    test('nothing planned gives nothing', () {
      expect(MedicineRules.dosesOn(const [], today), isEmpty);
    });
  });

  group('how a dose stands', () {
    final m = med();
    final dose = Dose(m, today, 480);
    final due = DateTime.utc(2026, 12, 13, 2); // 08:00 in Dhaka
    DoseLog log(DoseStatus s) =>
        DoseLog(id: 'l', medicineId: 'm1', day: today, slot: 480, status: s);

    test('upcoming, then due, then missed after three hours', () {
      expect(
        MedicineRules.stateOf(
          dose,
          const [],
          due,
          due.subtract(const Duration(minutes: 1)),
        ),
        DoseState.upcoming,
      );
      expect(MedicineRules.stateOf(dose, const [], due, due), DoseState.due);
      expect(
        MedicineRules.stateOf(
          dose,
          const [],
          due,
          due.add(const Duration(hours: 2, minutes: 59)),
        ),
        DoseState.due,
      );
      expect(
        MedicineRules.stateOf(
          dose,
          const [],
          due,
          due.add(const Duration(hours: 3)),
        ),
        DoseState.missed,
      );
    });

    test('an answer wins at any time', () {
      for (final now in [
        due.subtract(const Duration(hours: 1)),
        due,
        due.add(const Duration(days: 3)),
      ]) {
        expect(
          MedicineRules.stateOf(dose, [log(DoseStatus.taken)], due, now),
          DoseState.taken,
        );
        expect(
          MedicineRules.stateOf(dose, [log(DoseStatus.skipped)], due, now),
          DoseState.skipped,
        );
      }
    });

    test('an answer for another medicine, day or time does not count', () {
      final others = [
        DoseLog(
          id: '1',
          medicineId: 'zz',
          day: today,
          slot: 480,
          status: DoseStatus.taken,
        ),
        DoseLog(
          id: '2',
          medicineId: 'm1',
          day: today.addDays(-1),
          slot: 480,
          status: DoseStatus.taken,
        ),
        DoseLog(
          id: '3',
          medicineId: 'm1',
          day: today,
          slot: 481,
          status: DoseStatus.taken,
        ),
      ];
      expect(
        MedicineRules.stateOf(
          dose,
          others,
          due,
          due.add(const Duration(days: 1)),
        ),
        DoseState.missed,
      );
    });
  });

  group('adherence', () {
    test('taken out of everything whose time has passed', () {
      final a = Adherence.of([
        DoseState.taken,
        DoseState.taken,
        DoseState.skipped,
        DoseState.missed,
        DoseState.upcoming,
        DoseState.due,
      ]);
      expect([a.taken, a.skipped, a.missed, a.counted], [2, 1, 1, 4]);
      expect(a.percent, 50);
    });

    test('rounded down, never up to 100', () {
      expect(
        Adherence.of([DoseState.taken, DoseState.taken, DoseState.missed])
            .percent,
        66,
      );
      expect(
        Adherence.of([
          for (var i = 0; i < 199; i++) DoseState.taken,
          DoseState.missed,
        ]).percent,
        99,
      );
    });

    test('nothing counted yet is no percentage, not 0 or 100', () {
      expect(Adherence.of(const []).percent, isNull);
      expect(Adherence.of([DoseState.upcoming, DoseState.due]).percent, isNull);
    });

    test('all taken is 100, none is 0', () {
      expect(Adherence.of([DoseState.taken]).percent, 100);
      expect(Adherence.of([DoseState.missed, DoseState.skipped]).percent, 0);
    });
  });
}
