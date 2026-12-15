import '../../../shared/time/user_clock.dart';
import 'medicine.dart';

/// One daily reminder: at [minutesOfDay] every day, until it is replaced.
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.body,
    required this.minutesOfDay,
  });

  /// Stable for a medicine and time, so replacing the plan updates rather
  /// than duplicates.
  final int id;
  final String title;
  final String body;
  final int minutesOfDay;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.minutesOfDay == minutesOfDay;

  @override
  int get hashCode => Object.hash(id, title, body, minutesOfDay);
}

/// Sets the phone's reminders. The real one uses the notifications package;
/// tests use a fake.
abstract class ReminderScheduler {
  /// Asks the user for permission to show notifications (once). True when
  /// notifications are allowed.
  Future<bool> requestPermission();

  /// True when notifications are allowed now, without asking.
  Future<bool> isAllowed();

  /// Makes these the only reminders: any other planned one is removed.
  Future<void> replaceAll(List<Reminder> reminders);
}

abstract class ReminderPlan {
  /// A number for a medicine and time that stays the same between runs (the
  /// default `hashCode` of a string does not), and fits a notification id.
  static int idFor(String medicineId, int minutesOfDay) {
    var h = 17;
    for (final c in '$medicineId@$minutesOfDay'.codeUnits) {
      h = (h * 31 + c) & 0x3fffffff;
    }
    return h;
  }

  /// The reminders for [medicines] as of [today]: every time of every
  /// medicine that has reminders on and is still going. [title] and [body]
  /// make the words (in the app's language).
  static List<Reminder> build(
    Iterable<Medicine> medicines,
    CalendarDay today, {
    required String Function() title,
    required String Function(Medicine) body,
  }) {
    final out = <Reminder>[];
    for (final m in medicines) {
      if (!m.remind) continue;
      final end = m.endDay;
      if (end != null && end.compareTo(today) < 0) continue;
      for (final t in m.times) {
        out.add(
          Reminder(
            id: idFor(m.id, t),
            title: title(),
            body: body(m),
            minutesOfDay: t,
          ),
        );
      }
    }
    return out;
  }
}
