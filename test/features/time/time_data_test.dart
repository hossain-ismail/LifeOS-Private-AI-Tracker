import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/time/data/time_repository_impl.dart';
import 'package:lifeos/features/time/domain/default_activities.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/features/time/domain/time_rules.dart';
import 'package:lifeos/features/time/domain/time_use_cases.dart';
import 'package:lifeos/shared/time/user_clock.dart';

const today = CalendarDay(2026, 12, 13);

void main() {
  late AppDatabase db;
  late TimeRepositoryImpl entries;
  late ActivityCategoryRepositoryImpl categories;
  late AddTimeEntry add;
  late UpdateTimeEntry update;
  late String learning;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    entries = TimeRepositoryImpl(db.timeEntryDao);
    categories = ActivityCategoryRepositoryImpl(db);
    await categories.seedOnce();
    learning = (await categories.getAll()).first.id;
    add = AddTimeEntry(entries, categories, () => today);
    update = UpdateTimeEntry(entries, categories, () => today);
  });
  tearDown(() => db.close());

  TimeEntryDraft draft({
    String? cat,
    String topic = 'Kotlin',
    int minutes = 300,
    CalendarDay day = today,
    String? note,
  }) => TimeEntryDraft(
    categoryId: cat ?? learning,
    topic: topic,
    minutes: minutes,
    day: day,
    note: note,
  );

  group('starting categories', () {
    test('the built-in ones are added once, in order', () async {
      final all = await categories.getAll();
      expect(all.map((c) => c.systemKey), [
        for (final d in DefaultActivities.all) d.key,
      ]);
      expect(all.every((c) => c.isBuiltIn && c.name == null), isTrue);
    });

    test('a second call adds nothing, even after more were added', () async {
      expect(await categories.seedOnce(), isFalse);
      await AddActivityCategory(categories)(
        const ActivityCategoryDraft(
          name: 'Gym',
          iconKey: 'fitness_center',
          colorValue: 0xFF1E7F48,
        ),
      );
      expect(await categories.seedOnce(), isFalse);
      expect(
        await categories.getAll(),
        hasLength(DefaultActivities.all.length + 1),
      );
    });

    test('the first call on an empty database says it added them', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(await ActivityCategoryRepositoryImpl(fresh).seedOnce(), isTrue);
    });
  });

  group('adding and reading entries', () {
    test('what is saved comes back, topic trimmed, note kept', () async {
      final e = await add(draft(topic: '  Kotlin   basics ', note: ' ch 3 '));
      expect(e.topic, 'Kotlin basics');
      expect(e.minutes, 300);
      expect(e.day, today);
      expect(e.note, 'ch 3');
      expect(e.categoryId, learning);
    });

    test('an empty note is stored as none; no topic is allowed', () async {
      final e = await add(draft(topic: '', note: '   '));
      expect(e.note, isNull);
      expect(e.topic, '');
    });

    test('a day range includes both end days and nothing outside', () async {
      for (var d = -3; d <= 3; d++) {
        await add(draft(day: today.addDays(d - 3), minutes: 10 + d + 3));
      }
      // Days: today-6 .. today. Ask for today-4 .. today-2.
      final got = await entries
          .watchRange(today.addDays(-4), today.addDays(-2))
          .first;
      expect(got.map((e) => e.day).toSet(), {
        today.addDays(-4),
        today.addDays(-3),
        today.addDays(-2),
      });
      expect(got, hasLength(3));
    });

    test('a day range works across a month and a year boundary', () async {
      for (final (d, t) in [
        (const CalendarDay(2025, 12, 31), 'dec31'),
        (const CalendarDay(2026, 1, 1), 'jan1'),
        (const CalendarDay(2026, 11, 30), 'nov30'),
        (const CalendarDay(2026, 12, 1), 'dec1'),
        (const CalendarDay(2026, 12, 2), 'dec2'),
      ]) {
        await add(draft(day: d, topic: t));
      }
      final year = await entries
          .watchRange(
            const CalendarDay(2025, 12, 31),
            const CalendarDay(2026, 1, 1),
          )
          .first;
      expect(year.map((e) => e.topic).toSet(), {'dec31', 'jan1'});
      final month = await entries
          .watchRange(
            const CalendarDay(2026, 11, 30),
            const CalendarDay(2026, 12, 1),
          )
          .first;
      expect(month.map((e) => e.topic).toSet(), {'nov30', 'dec1'});
    });

    test('newest day first, then the most recently added', () async {
      await add(draft(day: today.addDays(-2), topic: 'old'));
      await add(draft(topic: 'first today'));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await add(draft(topic: 'second today'));
      final got = await entries.watchRange(today.addDays(-5), today).first;
      expect(got.map((e) => e.topic), ['second today', 'first today', 'old']);
    });

    test('entriesOn gives one day', () async {
      await add(draft(topic: 'a'));
      await add(draft(day: today.addDays(-1), topic: 'b'));
      expect((await entries.entriesOn(today)).single.topic, 'a');
    });

    test('text with quotes is stored as typed, never run', () async {
      const nasty = "x'); DROP TABLE time_entries; --";
      await add(draft(topic: nasty, note: nasty));
      final got = await entries.entriesOn(today);
      expect(got.single.topic, nasty);
      expect(got.single.note, nasty);
    });
  });

  group('changing and deleting', () {
    test('update changes every field', () async {
      final e = await add(draft());
      final other = (await categories.getAll())[1].id;
      await update(
        e.id,
        draft(
          cat: other,
          topic: 'Flutter',
          minutes: 45,
          day: today.addDays(-1),
          note: 'x',
        ),
      );
      final got = (await entries.byId(e.id))!;
      expect(got.categoryId, other);
      expect(got.topic, 'Flutter');
      expect(got.minutes, 45);
      expect(got.day, today.addDays(-1));
      expect(got.note, 'x');
    });

    test('update can clear the note', () async {
      final e = await add(draft(note: 'hello'));
      await update(e.id, draft());
      expect((await entries.byId(e.id))!.note, isNull);
    });

    test('updating something that is gone fails clearly', () async {
      final e = await add(draft());
      await DeleteTimeEntry(entries)(e.id);
      await expectLater(
        update(e.id, draft()),
        throwsA(
          isA<TimeException>().having(
            (x) => x.error,
            'error',
            TimeError.notFound,
          ),
        ),
      );
    });

    test(
      'delete hides it everywhere, but the row is kept (soft delete)',
      () async {
        final e = await add(draft());
        await DeleteTimeEntry(entries)(e.id);
        expect(await entries.byId(e.id), isNull);
        expect(await entries.entriesOn(today), isEmpty);
        expect((await entries.watchRange(today, today).first), isEmpty);
        expect(await db.select(db.timeEntries).get(), hasLength(1));
      },
    );
  });

  group('the rules are enforced when saving', () {
    Matcher fails(TimeError error) =>
        throwsA(isA<TimeException>().having((x) => x.error, 'error', error));

    test('duration', () async {
      await expectLater(
        add(draft(minutes: 0)),
        fails(TimeError.durationInvalid),
      );
      await expectLater(
        add(draft(minutes: 1441)),
        fails(TimeError.durationTooLong),
      );
      await add(draft(minutes: 1));
      await add(draft(minutes: 1440, topic: 'all day'));
    });

    test('a future day', () async {
      await expectLater(
        add(draft(day: today.addDays(1))),
        fails(TimeError.futureDate),
      );
      await add(draft(day: today));
    });

    test('a category that is not there', () async {
      await expectLater(
        add(draft(cat: 'nope')),
        fails(TimeError.categoryUnavailable),
      );
    });

    test('lengths', () async {
      await expectLater(
        add(draft(topic: 'a' * 41)),
        fails(TimeError.topicTooLong),
      );
      await expectLater(
        add(draft(note: 'a' * 201)),
        fails(TimeError.noteTooLong),
      );
    });

    test('nothing is stored when it is refused', () async {
      await expectLater(add(draft(minutes: 0)), throwsA(isA<TimeException>()));
      expect(await db.select(db.timeEntries).get(), isEmpty);
    });
  });

  group('topics to suggest', () {
    test(
      'most recent first, each once, capitals ignored, none skipped',
      () async {
        await add(draft(topic: 'Kotlin'));
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await add(draft(topic: 'Flutter'));
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await add(draft(topic: ''));
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await add(draft(topic: 'kotlin'));
        expect(await entries.watchTopics().first, ['kotlin', 'Flutter']);
      },
    );

    test('a deleted entry no longer suggests its topic', () async {
      final e = await add(draft(topic: 'Gone'));
      await DeleteTimeEntry(entries)(e.id);
      expect(await entries.watchTopics().first, isEmpty);
    });

    test('the list is limited', () async {
      for (var i = 0; i < 5; i++) {
        await add(draft(topic: 'topic $i'));
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(await entries.watchTopics(limit: 3).first, hasLength(3));
      expect((await entries.watchTopics(limit: 3).first).first, 'topic 4');
    });
  });

  group('own categories', () {
    test('added at the end, name trimmed', () async {
      final c = await AddActivityCategory(categories)(
        const ActivityCategoryDraft(
          name: '  Gym  time ',
          iconKey: 'fitness_center',
          colorValue: 0xFF1E7F48,
        ),
      );
      expect(c.name, 'Gym time');
      expect(c.isBuiltIn, isFalse);
      expect((await categories.getAll()).last.id, c.id);
    });

    test('empty, too long and repeated names are refused', () async {
      final addCategory = AddActivityCategory(categories);
      ActivityCategoryDraft named(String n) => ActivityCategoryDraft(
        name: n,
        iconKey: 'more_horiz',
        colorValue: 0xFF000000,
      );
      await addCategory(named('Gym'));
      for (final (name, error) in [
        ('  ', TimeError.nameEmpty),
        ('a' * 31, TimeError.nameTooLong),
        (' gYm ', TimeError.nameTaken),
      ]) {
        await expectLater(
          addCategory(named(name)),
          throwsA(isA<TimeException>().having((x) => x.error, 'e', error)),
          reason: name,
        );
      }
    });
  });
}
