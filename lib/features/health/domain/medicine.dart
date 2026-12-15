import '../../../shared/time/user_clock.dart';

/// Whether a medicine is taken with food.
enum FoodRelation { any, before, after }

/// A medicine and when it is taken. The times are minutes since midnight
/// (8:00 is 480), at most six a day.
///
/// A change of times or dose is made by ending this medicine and starting a
/// new one, so what was planned in the past is never rewritten.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.dose,
    required this.times,
    required this.food,
    required this.startDay,
    required this.endDay,
    required this.remind,
  });

  final String id;
  final String name;

  /// What to take at each time, in the user's words ("1 tablet"). May be
  /// empty.
  final String dose;
  final List<int> times;
  final FoodRelation food;

  /// The first day it is taken.
  final CalendarDay startDay;

  /// The last day it is taken (included), or null when it goes on.
  final CalendarDay? endDay;

  /// Whether the phone reminds at each time.
  final bool remind;

  /// True when it is taken on [day].
  bool isActiveOn(CalendarDay day) =>
      day.compareTo(startDay) >= 0 &&
      (endDay == null || day.compareTo(endDay!) <= 0);
}

class MedicineDraft {
  const MedicineDraft({
    required this.name,
    required this.dose,
    required this.times,
    required this.food,
    required this.startDay,
    this.endDay,
    this.remind = true,
  });

  final String name;
  final String dose;
  final List<int> times;
  final FoodRelation food;
  final CalendarDay startDay;
  final CalendarDay? endDay;
  final bool remind;
}

enum DoseStatus { taken, skipped }

/// What the user said about one dose.
class DoseLog {
  const DoseLog({
    required this.id,
    required this.medicineId,
    required this.day,
    required this.slot,
    required this.status,
  });

  final String id;
  final String medicineId;
  final CalendarDay day;

  /// The time of the dose, minutes since midnight.
  final int slot;
  final DoseStatus status;
}
