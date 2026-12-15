import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/health/data/medicine_repository_impl.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/medicine_rules.dart';
import 'package:lifeos/features/health/domain/medicine_use_cases.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13);

void main() {
  late AppDatabase db;
  late MedicineRepositoryImpl repo;
  late AddMedicine add;
  late ChangeMedicine change;
  late StopMedicine stop;
  late AnswerDose answer;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = MedicineRepositoryImpl(db);
    add = AddMedicine(repo);
    change = ChangeMedicine(repo);
    stop = StopMedicine(repo);
    answer = AnswerDose(repo);
  });
  tearDown(() => db.close());

  MedicineDraft draft({
    String name = 'Napa',
    String dose = '1 tablet',
    List<int> times = const [480, 1260],
    CalendarDay? start,
    CalendarDay? end,
    FoodRelation food = FoodRelation.after,
    bool remind = true,
  }) => MedicineDraft(
    name: name,
    dose: dose,
    times: times,
    food: food,
    startDay: start ?? today,
    endDay: end,
    remind: remind,
  );

  Future<List<Medicine>> all() => repo.getAll();
  Matcher fails(MedicineError e) =>
      throwsA(isA<MedicineException>().having((x) => x.error, 'e', e));

  group('adding', () {
    test('what is saved comes back, tidied', () async {
      final m = await add(
        draft(
          name: '  Napa   Extra ',
          dose: ' 1  tab ',
          times: const [1260, 480, 480],
        ),
      );
      expect(m.id, isNotEmpty);
      expect(m.name, 'Napa Extra');
      expect(m.dose, '1 tab');
      expect(m.times, [480, 1260]);
      expect(m.food, FoodRelation.after);
      expect(m.startDay, today);
      expect(m.endDay, isNull);
      expect(m.remind, isTrue);
    });

    test('a last day and no reminder are kept', () async {
      final m = await add(draft(end: today.addDays(29), remind: false));
      expect(m.endDay, today.addDays(29));
      expect(m.remind, isFalse);
    });

    test('rules are enforced and nothing is stored when refused', () async {
      await expectLater(add(draft(name: ' ')), fails(MedicineError.nameEmpty));
      await expectLater(
        add(draft(times: const [])),
        fails(MedicineError.noTimes),
      );
      await expectLater(
        add(draft(end: today.addDays(-1))),
        fails(MedicineError.endBeforeStart),
      );
      expect(await db.select(db.medicines).get(), isEmpty);
    });

    test('text with quotes is stored as typed, never run', () async {
      const nasty = "x'); DROP TABLE medicines; --";
      final m = await add(draft(name: nasty, dose: nasty.substring(0, 29)));
      expect(m.name, nasty);
      expect(await db.select(db.medicines).get(), hasLength(1));
    });

    test('they come back oldest first and update live', () async {
      final counts = <int>[];
      final sub = repo.watchAll().listen((l) => counts.add(l.length));
      await add(draft(name: 'A'));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await add(draft(name: 'B'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();
      expect(counts.last, 2);
      expect((await all()).map((m) => m.name), ['A', 'B']);
    });
  });

  group('changing', () {
    test('only name, dose, food or reminder: changed in place', () async {
      final m = await add(draft());
      await change(
        m.id,
        draft(
          name: 'Paracetamol',
          dose: '2 tabs',
          food: FoodRelation.before,
          remind: false,
        ),
        today: today.addDays(5),
      );
      final list = await all();
      expect(list, hasLength(1));
      expect(list.single.id, m.id);
      expect(
        [
          list.single.name,
          list.single.dose,
          list.single.food,
          list.single.remind,
        ],
        ['Paracetamol', '2 tabs', FoodRelation.before, false],
      );
    });

    test('new times for one already taken: the old one ends yesterday, a new starts today', () async {
      final m = await add(draft(start: today.addDays(-10)));
      await change(
        m.id,
        draft(times: const [540, 1320], start: today.addDays(-10)),
        today: today,
      );
      final list = await all();
      expect(list, hasLength(2));
      final old = list.firstWhere((x) => x.id == m.id);
      final fresh = list.firstWhere((x) => x.id != m.id);
      expect(old.times, [480, 1260], reason: 'the past is not rewritten');
      expect(old.endDay, today.addDays(-1));
      expect(fresh.times, [540, 1320]);
      expect(fresh.startDay, today);
      expect(fresh.name, 'Napa');
      // Yesterday still plans the old times, today the new ones.
      expect(
        MedicineRules.dosesOn(list, today.addDays(-1)).map((d) => d.slot),
        [480, 1260],
      );
      expect(MedicineRules.dosesOn(list, today).map((d) => d.slot), [
        540,
        1320,
      ]);
    });

    test(
      'a new last day for one already taken is a new schedule too',
      () async {
        final m = await add(draft(start: today.addDays(-3)));
        await change(
          m.id,
          draft(start: today.addDays(-3), end: today.addDays(10)),
          today: today,
        );
        final list = await all();
        expect(list, hasLength(2));
        expect(list.firstWhere((x) => x.id != m.id).endDay, today.addDays(10));
      },
    );

    test('one that starts today or later is rewritten in place', () async {
      final m = await add(draft(start: today));
      await change(m.id, draft(times: const [600]), today: today);
      final list = await all();
      expect(list, hasLength(1));
      expect(list.single.times, [600]);
      expect(list.single.startDay, today);
    });

    test('an in-place change also sets the last day', () async {
      final m = await add(draft(start: today));
      await change(m.id, draft(end: today.addDays(6)), today: today);
      expect((await all()).single.endDay, today.addDays(6));
      await change(m.id, draft(), today: today);
      expect((await all()).single.endDay, isNull, reason: 'and can clear it');
    });

    test('the doses taken so far are kept with the old medicine', () async {
      final m = await add(draft(start: today.addDays(-10)));
      await answer(Dose(m, today.addDays(-1), 480), DoseStatus.taken);
      await change(
        m.id,
        draft(times: const [540], start: today.addDays(-10)),
        today: today,
      );
      final logs = await repo.watchLogs(today.addDays(-5), today).first;
      expect(logs.single.medicineId, m.id);
    });

    test('rules apply, and a medicine that is gone fails clearly', () async {
      final m = await add(draft());
      await expectLater(
        change(m.id, draft(times: const []), today: today),
        fails(MedicineError.noTimes),
      );
      await stop(m.id, today: today);
      await repo.delete(m.id);
      await expectLater(
        change(m.id, draft(), today: today),
        fails(MedicineError.notFound),
      );
    });
  });

  group('stopping and deleting', () {
    test(
      'stopping ends it yesterday: today it is not planned, yesterday it was',
      () async {
        final m = await add(draft(start: today.addDays(-5)));
        await stop(m.id, today: today);
        final list = await all();
        expect(list.single.endDay, today.addDays(-1));
        expect(MedicineRules.dosesOn(list, today), isEmpty);
        expect(MedicineRules.dosesOn(list, today.addDays(-1)), isNotEmpty);
      },
    );

    test('one that has not started yet is removed', () async {
      final m = await add(draft(start: today.addDays(3)));
      await stop(m.id, today: today);
      expect(await all(), isEmpty);
    });

    test('deleting hides it and its answers but keeps the rows', () async {
      final m = await add(draft());
      await answer(Dose(m, today, 480), DoseStatus.taken);
      await repo.delete(m.id);
      expect(await repo.byId(m.id), isNull);
      expect(await all(), isEmpty);
      expect(await repo.watchLogs(today, today).first, isEmpty);
      expect(await db.select(db.medicines).get(), hasLength(1));
      expect(await db.select(db.medicineLogs).get(), hasLength(1));
    });
  });

  group('answers for doses', () {
    test('taken, then changed to skipped: one answer, not two', () async {
      final m = await add(draft());
      final dose = Dose(m, today, 480);
      await answer(dose, DoseStatus.taken);
      await answer(dose, DoseStatus.skipped);
      final logs = await repo.watchLogs(today, today).first;
      expect(logs, hasLength(1));
      expect(logs.single.status, DoseStatus.skipped);
      expect(await db.select(db.medicineLogs).get(), hasLength(1));
    });

    test('each time of the day has its own answer', () async {
      final m = await add(draft());
      await answer(Dose(m, today, 480), DoseStatus.taken);
      await answer(Dose(m, today, 1260), DoseStatus.skipped);
      final logs = await repo.watchLogs(today, today).first;
      expect(
        {for (final l in logs) l.slot: l.status},
        {480: DoseStatus.taken, 1260: DoseStatus.skipped},
      );
    });

    test('clearing makes it unanswered again', () async {
      final m = await add(draft());
      final dose = Dose(m, today, 480);
      await answer(dose, DoseStatus.taken);
      await answer.clear(dose);
      expect(await repo.watchLogs(today, today).first, isEmpty);
      await answer(dose, DoseStatus.skipped);
      expect(
        (await repo.watchLogs(today, today).first).single.status,
        DoseStatus.skipped,
      );
    });

    test('clearing one time leaves the other times answered', () async {
      final m = await add(draft());
      await answer(Dose(m, today, 480), DoseStatus.taken);
      await answer(Dose(m, today, 1260), DoseStatus.taken);
      await answer.clear(Dose(m, today, 480));
      final logs = await repo.watchLogs(today, today).first;
      expect(logs.map((l) => l.slot), [1260]);
    });

    test('the range includes both end days and nothing outside', () async {
      final m = await add(draft(start: today.addDays(-10)));
      for (final d in [-3, -2, -1, 0]) {
        await answer(Dose(m, today.addDays(d), 480), DoseStatus.taken);
      }
      final logs = await repo
          .watchLogs(today.addDays(-2), today.addDays(-1))
          .first;
      expect(
        {for (final l in logs) l.day},
        {today.addDays(-2), today.addDays(-1)},
      );
    });

    test('works across a month and year boundary', () async {
      final m = await add(draft(start: const CalendarDay(2025, 12, 1)));
      await answer(
        Dose(m, const CalendarDay(2025, 12, 31), 480),
        DoseStatus.taken,
      );
      await answer(
        Dose(m, const CalendarDay(2026, 1, 1), 480),
        DoseStatus.taken,
      );
      final logs = await repo
          .watchLogs(
            const CalendarDay(2025, 12, 31),
            const CalendarDay(2026, 1, 1),
          )
          .first;
      expect(logs, hasLength(2));
      expect(
        await repo
            .watchLogs(
              const CalendarDay(2026, 1, 2),
              const CalendarDay(2026, 1, 9),
            )
            .first,
        isEmpty,
      );
    });
  });
}
