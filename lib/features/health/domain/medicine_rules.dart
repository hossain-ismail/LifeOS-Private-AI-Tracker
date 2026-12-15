import 'package:characters/characters.dart';

import '../../../shared/time/user_clock.dart';
import 'medicine.dart';

enum MedicineError {
  nameEmpty,
  nameTooLong,
  doseTooLong,
  noTimes,
  tooManyTimes,
  timeInvalid,
  endBeforeStart,
  notFound,
}

class MedicineException implements Exception {
  const MedicineException(this.error);
  final MedicineError error;

  @override
  String toString() => 'MedicineException($error)';
}

/// How one dose stands right now.
enum DoseState { upcoming, due, taken, skipped, missed }

/// One planned dose.
class Dose {
  const Dose(this.medicine, this.day, this.slot);

  final Medicine medicine;
  final CalendarDay day;

  /// Minutes since midnight.
  final int slot;
}

abstract class MedicineRules {
  static const int maxNameLength = 40;
  static const int maxDoseLength = 30;
  static const int maxTimes = 6;

  /// A dose with no answer is "missed" this long after its time. Never
  /// stored: it is worked out again each time.
  static const Duration grace = Duration(hours: 3);

  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Times in order with repeats removed.
  static List<int> tidyTimes(Iterable<int> times) =>
      (times.toSet().toList()..sort());

  static MedicineError? problem(MedicineDraft d) {
    final name = normalize(d.name);
    if (name.isEmpty) return MedicineError.nameEmpty;
    if (name.characters.length > maxNameLength)
      return MedicineError.nameTooLong;
    if (normalize(d.dose).characters.length > maxDoseLength) {
      return MedicineError.doseTooLong;
    }
    final times = tidyTimes(d.times);
    if (times.isEmpty) return MedicineError.noTimes;
    if (times.length > maxTimes) return MedicineError.tooManyTimes;
    if (times.any((t) => t < 0 || t > 1439)) return MedicineError.timeInvalid;
    final end = d.endDay;
    if (end != null && end.compareTo(d.startDay) < 0) {
      return MedicineError.endBeforeStart;
    }
    return null;
  }

  /// Every dose of [medicines] planned for [day], earliest first.
  static List<Dose> dosesOn(Iterable<Medicine> medicines, CalendarDay day) {
    final out = <Dose>[
      for (final m in medicines)
        if (m.isActiveOn(day))
          for (final t in tidyTimes(m.times)) Dose(m, day, t),
    ];
    out.sort((a, b) {
      final byTime = a.slot.compareTo(b.slot);
      return byTime != 0 ? byTime : a.medicine.name.compareTo(b.medicine.name);
    });
    return out;
  }

  /// The user's answer for a dose, if any.
  static DoseLog? logFor(Iterable<DoseLog> logs, Dose dose) {
    for (final l in logs) {
      if (l.medicineId == dose.medicine.id &&
          l.day == dose.day &&
          l.slot == dose.slot) {
        return l;
      }
    }
    return null;
  }

  /// How [dose] stands at [nowUtc]. [due] is the moment of the dose (UTC).
  static DoseState stateOf(
    Dose dose,
    Iterable<DoseLog> logs,
    DateTime due,
    DateTime nowUtc,
  ) {
    final log = logFor(logs, dose);
    if (log != null) {
      return log.status == DoseStatus.taken
          ? DoseState.taken
          : DoseState.skipped;
    }
    if (nowUtc.isBefore(due)) return DoseState.upcoming;
    if (nowUtc.isBefore(due.add(grace))) return DoseState.due;
    return DoseState.missed;
  }
}

/// How regularly the doses were taken.
class Adherence {
  const Adherence({
    required this.taken,
    required this.skipped,
    required this.missed,
  });

  final int taken;
  final int skipped;
  final int missed;

  /// Doses whose time (plus the grace) has passed.
  int get counted => taken + skipped + missed;

  /// Whole percent taken, rounded down, or null when nothing counts yet.
  int? get percent => counted == 0 ? null : taken * 100 ~/ counted;

  static Adherence of(Iterable<DoseState> states) {
    var taken = 0, skipped = 0, missed = 0;
    for (final s in states) {
      switch (s) {
        case DoseState.taken:
          taken++;
        case DoseState.skipped:
          skipped++;
        case DoseState.missed:
          missed++;
        case DoseState.upcoming:
        case DoseState.due:
          break;
      }
    }
    return Adherence(taken: taken, skipped: skipped, missed: missed);
  }
}
