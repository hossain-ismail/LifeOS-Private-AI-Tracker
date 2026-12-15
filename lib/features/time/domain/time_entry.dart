import '../../../shared/time/user_clock.dart';

/// What a stretch of time was spent on (Learning, Coding, Office work...).
class ActivityCategory {
  const ActivityCategory({
    required this.id,
    required this.systemKey,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.archived,
    required this.sortOrder,
  });

  final String id;

  /// Fixed name of a built-in one ("learning"); null for the user's own.
  final String? systemKey;

  /// Name of one the user made; null for built-in ones.
  final String? name;
  final String iconKey;
  final int colorValue;
  final bool archived;
  final int sortOrder;

  bool get isBuiltIn => systemKey != null;
}

class ActivityCategoryDraft {
  const ActivityCategoryDraft({
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  final String name;
  final String iconKey;
  final int colorValue;
}

/// One log line: "Kotlin, 5 hours, on this day".
class TimeEntry {
  const TimeEntry({
    required this.id,
    required this.categoryId,
    required this.topic,
    required this.minutes,
    required this.day,
    required this.note,
  });

  final String id;
  final String categoryId;

  /// What it was about ("Kotlin"). Empty when the user gave none.
  final String topic;

  /// Whole minutes, from 1 to 1440.
  final int minutes;

  /// The user's calendar day it counts for.
  final CalendarDay day;
  final String? note;
}

class TimeEntryDraft {
  const TimeEntryDraft({
    required this.categoryId,
    required this.topic,
    required this.minutes,
    required this.day,
    this.note,
  });

  final String categoryId;
  final String topic;
  final int minutes;
  final CalendarDay day;
  final String? note;
}
