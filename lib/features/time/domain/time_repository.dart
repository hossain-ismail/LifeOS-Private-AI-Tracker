import '../../../shared/time/user_clock.dart';
import 'time_entry.dart';

abstract class TimeRepository {
  /// Entries from [from] to [to], both days included, newest day first.
  Stream<List<TimeEntry>> watchRange(CalendarDay from, CalendarDay to);
  Future<List<TimeEntry>> entriesOn(CalendarDay day);
  Future<TimeEntry?> byId(String id);
  Future<TimeEntry> add(TimeEntryDraft draft);
  Future<void> update(String id, TimeEntryDraft draft);
  Future<void> delete(String id);

  /// Topics used before, the most recent first, each once.
  Stream<List<String>> watchTopics({int limit = 30});
}

abstract class ActivityCategoryRepository {
  Stream<List<ActivityCategory>> watchAll();
  Future<List<ActivityCategory>> getAll();
  Future<ActivityCategory?> byId(String id);
  Future<ActivityCategory> add(ActivityCategoryDraft draft);

  /// Adds the starting categories, once ever. True if it added them now.
  Future<bool> seedOnce();
}
