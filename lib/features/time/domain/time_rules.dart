import 'package:characters/characters.dart';

import '../../../shared/time/user_clock.dart';
import 'duration_parser.dart';
import 'time_entry.dart';

/// Why a time entry or a category was refused.
enum TimeError {
  durationInvalid,
  durationTooLong,
  topicTooLong,
  nameEmpty,
  nameTooLong,
  nameTaken,
  noteTooLong,
  categoryUnavailable,
  futureDate,
  notFound,
}

class TimeException implements Exception {
  const TimeException(this.error);
  final TimeError error;

  @override
  String toString() => 'TimeException($error)';
}

/// The rules for time entries. Pure functions.
abstract class TimeRules {
  static const int maxTopicLength = 40;
  static const int maxNameLength = 30;
  static const int maxNoteLength = 200;

  /// Trims the ends and turns any run of spaces into one space.
  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Two topics are the same when only capitals or spacing differ.
  static String key(String text) => normalize(text).toLowerCase();

  static TimeError? durationProblem(int minutes) {
    if (minutes < DurationParser.minMinutes) return TimeError.durationInvalid;
    if (minutes > DurationParser.maxMinutes) return TimeError.durationTooLong;
    return null;
  }

  static TimeError? topicProblem(String raw) =>
      normalize(raw).characters.length > maxTopicLength
      ? TimeError.topicTooLong
      : null;

  static TimeError? nameProblem(String raw) {
    final name = normalize(raw);
    if (name.isEmpty) return TimeError.nameEmpty;
    if (name.characters.length > maxNameLength) return TimeError.nameTooLong;
    return null;
  }

  static TimeError? noteProblem(String? raw) =>
      raw != null && raw.trim().characters.length > maxNoteLength
      ? TimeError.noteTooLong
      : null;

  /// The first problem with [draft], or null. [today] is the user's today.
  static TimeError? draftProblem(TimeEntryDraft draft, CalendarDay today) =>
      durationProblem(draft.minutes) ??
      topicProblem(draft.topic) ??
      noteProblem(draft.note) ??
      (draft.day.compareTo(today) > 0 ? TimeError.futureDate : null);

  /// Minutes in [entries], leaving out the one being changed.
  static int dayTotal(Iterable<TimeEntry> entries, {String? except}) => [
    for (final e in entries)
      if (e.id != except) e.minutes,
  ].fold(0, (a, b) => a + b);

  /// True when adding [minutes] to what is already logged goes past 24 hours.
  static bool exceedsDay(int alreadyLogged, int minutes) =>
      alreadyLogged + minutes > DurationParser.maxMinutes;

  /// The entry on the same category and topic (a topic must be given), if
  /// any, so the screen can offer to add to it instead of a second line.
  static TimeEntry? sameTopic(
    Iterable<TimeEntry> entries, {
    required String categoryId,
    required String topic,
    String? except,
  }) {
    final wanted = key(topic);
    if (wanted.isEmpty) return null;
    for (final e in entries) {
      if (e.id != except &&
          e.categoryId == categoryId &&
          key(e.topic) == wanted) {
        return e;
      }
    }
    return null;
  }
}
