import '../../../shared/time/user_clock.dart';
import 'time_entry.dart';
import 'time_repository.dart';
import 'time_rules.dart';

class WatchTimeEntries {
  const WatchTimeEntries(this._repository);
  final TimeRepository _repository;

  Stream<List<TimeEntry>> call(CalendarDay from, CalendarDay to) =>
      _repository.watchRange(from, to);
}

class WatchTopics {
  const WatchTopics(this._repository);
  final TimeRepository _repository;

  Stream<List<String>> call() => _repository.watchTopics();
}

class WatchActivityCategories {
  const WatchActivityCategories(this._repository);
  final ActivityCategoryRepository _repository;

  Stream<List<ActivityCategory>> call() => _repository.watchAll();
}

class LoadDay {
  const LoadDay(this._repository);
  final TimeRepository _repository;

  Future<List<TimeEntry>> call(CalendarDay day) => _repository.entriesOn(day);
}

class EnsureTimeDefaults {
  const EnsureTimeDefaults(this._repository);
  final ActivityCategoryRepository _repository;

  Future<bool> call() => _repository.seedOnce();
}

/// Checks a draft against the rules and the stored categories.
Future<TimeEntryDraft> _checked(
  TimeEntryDraft draft,
  ActivityCategoryRepository categories,
  CalendarDay today,
) async {
  final problem = TimeRules.draftProblem(draft, today);
  if (problem != null) throw TimeException(problem);
  final category = await categories.byId(draft.categoryId);
  if (category == null || category.archived) {
    throw const TimeException(TimeError.categoryUnavailable);
  }
  final note = draft.note?.trim();
  return TimeEntryDraft(
    categoryId: draft.categoryId,
    topic: TimeRules.normalize(draft.topic),
    minutes: draft.minutes,
    day: draft.day,
    note: note == null || note.isEmpty ? null : note,
  );
}

class AddTimeEntry {
  const AddTimeEntry(this._entries, this._categories, this._today);
  final TimeRepository _entries;
  final ActivityCategoryRepository _categories;
  final CalendarDay Function() _today;

  /// Throws [TimeException] when something is not acceptable.
  Future<TimeEntry> call(TimeEntryDraft draft) async =>
      _entries.add(await _checked(draft, _categories, _today()));
}

class UpdateTimeEntry {
  const UpdateTimeEntry(this._entries, this._categories, this._today);
  final TimeRepository _entries;
  final ActivityCategoryRepository _categories;
  final CalendarDay Function() _today;

  Future<void> call(String id, TimeEntryDraft draft) async {
    final checked = await _checked(draft, _categories, _today());
    if (await _entries.byId(id) == null) {
      throw const TimeException(TimeError.notFound);
    }
    await _entries.update(id, checked);
  }
}

class DeleteTimeEntry {
  const DeleteTimeEntry(this._entries);
  final TimeRepository _entries;

  Future<void> call(String id) => _entries.delete(id);
}

class AddActivityCategory {
  const AddActivityCategory(this._categories);
  final ActivityCategoryRepository _categories;

  /// A category of the user's own. Names must be new (capitals and spacing
  /// ignored).
  Future<ActivityCategory> call(ActivityCategoryDraft draft) async {
    final problem = TimeRules.nameProblem(draft.name);
    if (problem != null) throw TimeException(problem);
    final key = TimeRules.key(draft.name);
    final existing = await _categories.getAll();
    if (existing.any((c) => c.name != null && TimeRules.key(c.name!) == key)) {
      throw const TimeException(TimeError.nameTaken);
    }
    return _categories.add(
      ActivityCategoryDraft(
        name: TimeRules.normalize(draft.name),
        iconKey: draft.iconKey,
        colorValue: draft.colorValue,
      ),
    );
  }
}
