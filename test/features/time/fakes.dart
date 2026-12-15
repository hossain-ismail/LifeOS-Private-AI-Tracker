import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/time/domain/default_activities.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/features/time/domain/time_repository.dart';
import 'package:lifeos/features/time/domain/time_rules.dart';
import 'package:lifeos/shared/time/user_clock.dart';

/// Activity categories kept in memory.
class FakeActivityCategoryRepository implements ActivityCategoryRepository {
  FakeActivityCategoryRepository([List<ActivityCategory>? start])
    : _items = [...?start];

  /// The built-in categories, with ids `k-learning`, `k-coding`...
  factory FakeActivityCategoryRepository.defaults() =>
      FakeActivityCategoryRepository([
        for (var i = 0; i < DefaultActivities.all.length; i++)
          ActivityCategory(
            id: 'k-${DefaultActivities.all[i].key}',
            systemKey: DefaultActivities.all[i].key,
            name: null,
            iconKey: DefaultActivities.all[i].iconKey,
            colorValue: DefaultActivities.all[i].colorValue,
            archived: false,
            sortOrder: i,
          ),
      ]);

  final List<ActivityCategory> _items;
  final _changes = StreamController<void>.broadcast();

  List<ActivityCategory> get items => List.unmodifiable(_items);

  @override
  Stream<List<ActivityCategory>> watchAll() async* {
    yield items;
    await for (final _ in _changes.stream) {
      yield items;
    }
  }

  @override
  Future<List<ActivityCategory>> getAll() async => items;

  @override
  Future<ActivityCategory?> byId(String id) async {
    for (final c in _items) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<ActivityCategory> add(ActivityCategoryDraft d) async {
    final c = ActivityCategory(
      id: newId(),
      systemKey: null,
      name: d.name,
      iconKey: d.iconKey,
      colorValue: d.colorValue,
      archived: false,
      sortOrder: _items.length,
    );
    _items.add(c);
    _changes.add(null);
    return c;
  }

  @override
  Future<bool> seedOnce() async => false;
}

/// Time entries kept in memory.
class FakeTimeRepository implements TimeRepository {
  FakeTimeRepository([List<TimeEntry>? start]) : _items = [...?start];

  /// A realistic week around 13 December 2026 (a Sunday). With the week
  /// starting on Saturday: the week is 12 to 18 December.
  ///
  /// 13 Dec: Kotlin 5h and Flutter 1h (Learning), Code review 1h 30m
  /// (Coding), an untitled 4h of Office work = 11h 30m.
  /// 12 Dec: Book 45m (Reading). 11 Dec (the week before): Dart 2h.
  factory FakeTimeRepository.sample() {
    TimeEntry e(
      String id,
      String category,
      String topic,
      int minutes,
      CalendarDay day, {
      String? note,
    }) => TimeEntry(
      id: id,
      categoryId: 'k-$category',
      topic: topic,
      minutes: minutes,
      day: day,
      note: note,
    );
    const today = CalendarDay(2026, 12, 13);
    return FakeTimeRepository([
      e('t1', 'learning', 'Kotlin', 300, today, note: 'Coroutines'),
      e('t2', 'learning', 'Flutter', 60, today),
      e('t3', 'coding', 'Code review', 90, today),
      e('t4', 'office_work', '', 240, today),
      e('t5', 'reading', 'Book', 45, today.addDays(-1)),
      e('t6', 'learning', 'Dart', 120, today.addDays(-2)),
    ]);
  }

  final List<TimeEntry> _items;
  final _changes = StreamController<void>.broadcast();

  /// Reading fails (to test that saving reports it).
  bool failWrites = false;

  List<TimeEntry> get items => List.unmodifiable(_items);

  List<TimeEntry> _between(CalendarDay from, CalendarDay to) => [
    for (final e in _items)
      if (e.day.compareTo(from) >= 0 && e.day.compareTo(to) <= 0) e,
  ];

  @override
  Stream<List<TimeEntry>> watchRange(CalendarDay from, CalendarDay to) async* {
    yield _between(from, to);
    await for (final _ in _changes.stream) {
      yield _between(from, to);
    }
  }

  @override
  Future<List<TimeEntry>> entriesOn(CalendarDay day) async =>
      _between(day, day);

  @override
  Future<TimeEntry?> byId(String id) async {
    for (final e in _items) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  Future<TimeEntry> add(TimeEntryDraft d) async {
    if (failWrites) throw StateError('database busy');
    final e = TimeEntry(
      id: newId(),
      categoryId: d.categoryId,
      topic: d.topic,
      minutes: d.minutes,
      day: d.day,
      note: d.note,
    );
    _items.insert(0, e);
    _changes.add(null);
    return e;
  }

  @override
  Future<void> update(String id, TimeEntryDraft d) async {
    if (failWrites) throw StateError('database busy');
    final i = _items.indexWhere((e) => e.id == id);
    _items[i] = TimeEntry(
      id: id,
      categoryId: d.categoryId,
      topic: d.topic,
      minutes: d.minutes,
      day: d.day,
      note: d.note,
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
    _changes.add(null);
  }

  @override
  Stream<List<String>> watchTopics({int limit = 30}) async* {
    List<String> topics() {
      final seen = <String>{};
      final out = <String>[];
      for (final e in _items) {
        final key = TimeRules.key(e.topic);
        if (key.isEmpty || !seen.add(key)) continue;
        out.add(e.topic);
      }
      return out.take(limit).toList();
    }

    yield topics();
    await for (final _ in _changes.stream) {
      yield topics();
    }
  }
}
