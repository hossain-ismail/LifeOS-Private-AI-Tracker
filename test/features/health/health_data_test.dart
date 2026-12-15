import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/health/data/health_repository_impl.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_rules.dart';
import 'package:lifeos/features/health/domain/health_use_cases.dart';

final now = DateTime.utc(2026, 12, 13, 10);
DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

void main() {
  late AppDatabase db;
  late HealthRepositoryImpl repo;
  late AddHealthRecord add;
  late UpdateHealthRecord update;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = HealthRepositoryImpl(db);
    add = AddHealthRecord(repo, () => now);
    update = UpdateHealthRecord(repo, () => now);
  });
  tearDown(() => db.close());

  BpRecord bp(int s, int d, {int minutesAgo = 0, int? pulse, String? note}) =>
      BpRecord(
        id: '',
        recordedAt: ago(minutesAgo),
        note: note,
        systolic: s,
        diastolic: d,
        pulse: pulse,
      );

  MetricRecord metric(HealthKind k, int x100, {int minutesAgo = 0}) =>
      MetricRecord(
        id: '',
        recordedAt: ago(minutesAgo),
        note: null,
        metric: k,
        valueX100: x100,
      );

  Future<List<HealthRecord>> all() =>
      repo.watchRange(ago(100000), now.add(const Duration(days: 1))).first;

  group('every kind is saved and read back exactly', () {
    test('blood pressure', () async {
      final saved = await add(bp(118, 76, pulse: 64, note: '  after tea '));
      final r = saved as BpRecord;
      expect(r.id, isNotEmpty);
      expect([r.systolic, r.diastolic, r.pulse], [118, 76, 64]);
      expect(r.note, 'after tea', reason: 'trimmed');
      expect(r.recordedAt, now);
    });

    test('glucose keeps its unit and context', () async {
      final saved = await add(
        GlucoseRecord(
          id: '',
          recordedAt: now,
          note: null,
          valueX100: 550,
          unit: GlucoseUnit.mmol,
          context: GlucoseContext.postMeal,
        ),
      );
      final r = saved as GlucoseRecord;
      expect(r.valueX100, 550);
      expect(r.unit, GlucoseUnit.mmol);
      expect(r.context, GlucoseContext.postMeal);
    });

    test('weight, height and heart rate share one table by type', () async {
      await add(metric(HealthKind.weight, 7250));
      await add(metric(HealthKind.height, 17500));
      await add(metric(HealthKind.heartRate, 7200));
      final list = (await all()).cast<MetricRecord>();
      expect(
        {for (final m in list) m.metric: m.valueX100},
        {
          HealthKind.weight: 7250,
          HealthKind.height: 17500,
          HealthKind.heartRate: 7200,
        },
      );
    });

    test('sleep keeps both moments and counts at the wake-up time', () async {
      final saved = await add(
        SleepRecord(
          id: '',
          note: null,
          startAt: ago(8 * 60),
          endAt: ago(0),
          quality: 4,
        ),
      );
      final r = saved as SleepRecord;
      expect(r.minutes, 480);
      expect(r.quality, 4);
      expect(r.recordedAt, now);
    });

    test('exercise keeps a typed calorie number, or none', () async {
      final a = await add(
        ExerciseRecord(
          id: '',
          recordedAt: now,
          note: null,
          activity: Activity.running,
          minutes: 30,
          intensity: Intensity.vigorous,
          distanceX100: 520,
          caloriesGiven: 310,
        ),
      );
      final b = await add(
        ExerciseRecord(
          id: '',
          recordedAt: ago(1),
          note: null,
          activity: Activity.yoga,
          minutes: 45,
          intensity: Intensity.light,
        ),
      );
      expect((a as ExerciseRecord).caloriesGiven, 310);
      expect(a.distanceX100, 520);
      expect((b as ExerciseRecord).caloriesGiven, isNull);
      expect(b.distanceX100, isNull);
    });
  });

  group('the list', () {
    test('all kinds together, newest first', () async {
      await add(bp(120, 80, minutesAgo: 60));
      await add(metric(HealthKind.weight, 7000, minutesAgo: 10));
      await add(bp(125, 82, minutesAgo: 30));
      final list = await all();
      expect(list.map((r) => r.kind), [
        HealthKind.weight,
        HealthKind.bp,
        HealthKind.bp,
      ]);
      expect((list[1] as BpRecord).systolic, 125);
    });

    test('a range includes its start and leaves out its end', () async {
      await add(bp(120, 80, minutesAgo: 120));
      await add(bp(121, 81, minutesAgo: 60));
      await add(bp(122, 82, minutesAgo: 0));
      final list = await repo.watchRange(ago(120), now).first;
      expect(list.map((r) => (r as BpRecord).systolic), [121, 120]);
    });

    test('an empty database gives an empty list, not a hang', () async {
      expect(await all(), isEmpty);
    });

    test('it updates when something is added', () async {
      final seen = <int>[];
      final sub = repo
          .watchRange(ago(1000), now.add(const Duration(days: 1)))
          .listen((l) => seen.add(l.length));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await add(bp(120, 80));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();
      expect(seen.first, 0);
      expect(seen.last, 1);
    });
  });

  group('the latest of each kind', () {
    test('the newest one wins, per kind', () async {
      await add(bp(120, 80, minutesAgo: 60));
      await add(bp(130, 85, minutesAgo: 5));
      await add(metric(HealthKind.weight, 7000, minutesAgo: 600));
      await add(metric(HealthKind.weight, 7100, minutesAgo: 20));
      await add(metric(HealthKind.height, 17500));
      final latest = await repo.watchLatest().first;
      expect((latest[HealthKind.bp]! as BpRecord).systolic, 130);
      expect((latest[HealthKind.weight]! as MetricRecord).valueX100, 7100);
      expect((latest[HealthKind.height]! as MetricRecord).valueX100, 17500);
      expect(latest.containsKey(HealthKind.heartRate), isFalse);
      expect(latest.containsKey(HealthKind.glucose), isFalse);
    });

    test('it is the newest for glucose, sleep and exercise too', () async {
      GlucoseRecord g(int x100, int minutesAgo) => GlucoseRecord(
        id: '',
        recordedAt: ago(minutesAgo),
        note: null,
        valueX100: x100,
        unit: GlucoseUnit.mgdl,
        context: GlucoseContext.random,
      );
      SleepRecord sl(int quality, int wokeMinutesAgo) => SleepRecord(
        id: '',
        note: null,
        startAt: ago(wokeMinutesAgo + 420),
        endAt: ago(wokeMinutesAgo),
        quality: quality,
      );
      ExerciseRecord ex(int minutes, int minutesAgo) => ExerciseRecord(
        id: '',
        recordedAt: ago(minutesAgo),
        note: null,
        activity: Activity.gym,
        minutes: minutes,
        intensity: Intensity.moderate,
      );
      // The newer one is added first, so "last added" cannot pass for it.
      await add(g(11000, 10));
      await add(g(9000, 500));
      await add(sl(5, 30));
      await add(sl(2, 2000));
      await add(ex(60, 20));
      await add(ex(15, 3000));
      final latest = await repo.watchLatest().first;
      expect((latest[HealthKind.glucose]! as GlucoseRecord).valueX100, 11000);
      expect((latest[HealthKind.sleep]! as SleepRecord).quality, 5);
      expect((latest[HealthKind.exercise]! as ExerciseRecord).minutes, 60);
    });

    test('nothing yet gives an empty map', () async {
      expect(await repo.watchLatest().first, isEmpty);
    });

    test('a deleted newest record falls back to the one before', () async {
      await add(bp(120, 80, minutesAgo: 60));
      final newest = await add(bp(130, 85));
      await DeleteHealthRecord(repo)(HealthKind.bp, newest.id);
      final latest = await repo.watchLatest().first;
      expect((latest[HealthKind.bp]! as BpRecord).systolic, 120);
    });
  });

  group('changing and deleting', () {
    test('an update changes the values and keeps the id', () async {
      final saved = await add(bp(120, 80));
      await update(
        BpRecord(
          id: saved.id,
          recordedAt: ago(30),
          note: 'later',
          systolic: 110,
          diastolic: 70,
          pulse: 60,
        ),
      );
      final r = (await repo.byId(HealthKind.bp, saved.id))! as BpRecord;
      expect([r.systolic, r.diastolic, r.pulse], [110, 70, 60]);
      expect(r.note, 'later');
      expect(r.recordedAt, ago(30));
      expect(await all(), hasLength(1));
    });

    test('an update can clear a note and a pulse', () async {
      final saved = await add(bp(120, 80, pulse: 70, note: 'x'));
      await update(bp(120, 80).copyWithId(saved.id));
      final r = (await repo.byId(HealthKind.bp, saved.id))! as BpRecord;
      expect(r.pulse, isNull);
      expect(r.note, isNull);
    });

    test('updating a record that is gone fails clearly', () async {
      final saved = await add(bp(120, 80));
      await DeleteHealthRecord(repo)(HealthKind.bp, saved.id);
      await expectLater(
        update(bp(120, 80).copyWithId(saved.id)),
        throwsA(
          isA<HealthException>().having(
            (e) => e.error,
            'e',
            HealthError.notFound,
          ),
        ),
      );
    });

    test('delete hides it everywhere but keeps the row', () async {
      final saved = await add(bp(120, 80));
      await DeleteHealthRecord(repo)(HealthKind.bp, saved.id);
      expect(await repo.byId(HealthKind.bp, saved.id), isNull);
      expect(await all(), isEmpty);
      expect(await db.select(db.bpRecords).get(), hasLength(1));
    });

    test(
      'deleting a weight leaves a height with the same id type alone',
      () async {
        final w = await add(metric(HealthKind.weight, 7000));
        await add(metric(HealthKind.height, 17500));
        await DeleteHealthRecord(repo)(HealthKind.weight, w.id);
        final list = (await all()).cast<MetricRecord>();
        expect(list.single.metric, HealthKind.height);
      },
    );

    test('an id of one kind does not find a record of another kind', () async {
      final w = await add(metric(HealthKind.weight, 7000));
      expect(await repo.byId(HealthKind.height, w.id), isNull);
      expect(await repo.byId(HealthKind.bp, w.id), isNull);
    });
  });

  group('every kind can be changed and deleted', () {
    final samples = <String, (HealthRecord, HealthRecord)>{
      'glucose': (
        GlucoseRecord(
          id: '',
          recordedAt: now,
          note: 'a',
          valueX100: 9000,
          unit: GlucoseUnit.mgdl,
          context: GlucoseContext.fasting,
        ),
        GlucoseRecord(
          id: '',
          recordedAt: ago(90),
          note: 'b',
          valueX100: 600,
          unit: GlucoseUnit.mmol,
          context: GlucoseContext.random,
        ),
      ),
      'weight': (
        MetricRecord(
          id: '',
          recordedAt: now,
          note: 'a',
          metric: HealthKind.weight,
          valueX100: 7000,
        ),
        MetricRecord(
          id: '',
          recordedAt: ago(90),
          note: 'b',
          metric: HealthKind.weight,
          valueX100: 7150,
        ),
      ),
      'sleep': (
        SleepRecord(
          id: '',
          note: 'a',
          startAt: ago(480),
          endAt: now,
          quality: 3,
        ),
        SleepRecord(
          id: '',
          note: 'b',
          startAt: ago(600),
          endAt: ago(120),
          quality: 5,
        ),
      ),
      'exercise': (
        ExerciseRecord(
          id: '',
          recordedAt: now,
          note: 'a',
          activity: Activity.walking,
          minutes: 30,
          intensity: Intensity.light,
        ),
        ExerciseRecord(
          id: '',
          recordedAt: ago(90),
          note: 'b',
          activity: Activity.cycling,
          minutes: 45,
          intensity: Intensity.vigorous,
          distanceX100: 1200,
          caloriesGiven: 400,
        ),
      ),
    };

    for (final entry in samples.entries) {
      test('${entry.key}: update changes every field', () async {
        final (first, second) = entry.value;
        final saved = await add(first);
        // Same record, new values, the saved id.
        final changed = switch (second) {
          GlucoseRecord() => GlucoseRecord(
            id: saved.id,
            recordedAt: second.recordedAt,
            note: second.note,
            valueX100: second.valueX100,
            unit: second.unit,
            context: second.context,
          ),
          MetricRecord() => MetricRecord(
            id: saved.id,
            recordedAt: second.recordedAt,
            note: second.note,
            metric: second.metric,
            valueX100: second.valueX100,
          ),
          SleepRecord() => SleepRecord(
            id: saved.id,
            note: second.note,
            startAt: second.startAt,
            endAt: second.endAt,
            quality: second.quality,
          ),
          ExerciseRecord() => ExerciseRecord(
            id: saved.id,
            recordedAt: second.recordedAt,
            note: second.note,
            activity: second.activity,
            minutes: second.minutes,
            intensity: second.intensity,
            distanceX100: second.distanceX100,
            caloriesGiven: second.caloriesGiven,
          ),
          BpRecord() => throw StateError('not used'),
        };
        await update(changed);
        final got = (await repo.byId(saved.kind, saved.id))!;
        expect(got.recordedAt, second.recordedAt);
        expect(got.note, second.note);
        switch ((got, second)) {
          case (final GlucoseRecord g, final GlucoseRecord e):
            expect(
              [g.valueX100, g.unit, g.context],
              [e.valueX100, e.unit, e.context],
            );
          case (final MetricRecord g, final MetricRecord e):
            expect(g.valueX100, e.valueX100);
          case (final SleepRecord g, final SleepRecord e):
            expect(
              [g.startAt, g.endAt, g.quality],
              [e.startAt, e.endAt, e.quality],
            );
          case (final ExerciseRecord g, final ExerciseRecord e):
            expect(
              [
                g.activity,
                g.minutes,
                g.intensity,
                g.distanceX100,
                g.caloriesGiven,
              ],
              [
                e.activity,
                e.minutes,
                e.intensity,
                e.distanceX100,
                e.caloriesGiven,
              ],
            );
          default:
            fail('kind changed');
        }
        expect(await all(), hasLength(1));
      });

      test('${entry.key}: delete hides it and keeps the row', () async {
        final saved = await add(entry.value.$1);
        await DeleteHealthRecord(repo)(saved.kind, saved.id);
        expect(await repo.byId(saved.kind, saved.id), isNull);
        expect(await all(), isEmpty);
      });
    }
  });

  group('the rules are enforced when saving', () {
    Matcher fails(HealthError e) =>
        throwsA(isA<HealthException>().having((x) => x.error, 'e', e));

    test('and nothing is stored when refused', () async {
      await expectLater(add(bp(70, 90)), fails(HealthError.bpOrder));
      await expectLater(
        add(bp(120, 80, minutesAgo: -60)),
        fails(HealthError.futureTime),
      );
      await expectLater(
        add(metric(HealthKind.weight, 10)),
        fails(HealthError.weightRange),
      );
      expect(await all(), isEmpty);
      expect(await db.select(db.bpRecords).get(), isEmpty);
    });

    test('an update is refused the same way', () async {
      final saved = await add(bp(120, 80));
      await expectLater(
        update(bp(70, 90).copyWithId(saved.id)),
        fails(HealthError.bpOrder),
      );
      expect(
        ((await repo.byId(HealthKind.bp, saved.id))! as BpRecord).systolic,
        120,
      );
    });
  });

  test('text with quotes is stored as typed, never run', () async {
    const nasty = "x'); DROP TABLE bp_records; --";
    final saved = await add(bp(120, 80, note: nasty));
    expect(saved.note, nasty);
    expect(await db.select(db.bpRecords).get(), hasLength(1));
  });
}

extension on BpRecord {
  BpRecord copyWithId(String id) => BpRecord(
    id: id,
    recordedAt: recordedAt,
    note: note,
    systolic: systolic,
    diastolic: diastolic,
    pulse: pulse,
  );
}
