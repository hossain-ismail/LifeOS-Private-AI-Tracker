import '../../../shared/time/user_clock.dart';
import 'medicine.dart';

abstract class MedicineRepository {
  /// Every medicine, including ended ones, oldest first.
  Stream<List<Medicine>> watchAll();
  Future<List<Medicine>> getAll();
  Future<Medicine?> byId(String id);
  Future<Medicine> add(MedicineDraft draft);

  /// Sets the last day of a medicine.
  Future<void> setEndDay(String id, CalendarDay? endDay);

  /// Changes what does not affect planned doses: name, dose, food and the
  /// reminder switch.
  Future<void> updateDetails(
    String id, {
    required String name,
    required String dose,
    required FoodRelation food,
    required bool remind,
  });

  /// Replaces the times and last day of a medicine that has not started
  /// before today (nothing in the past depends on them).
  Future<void> updateSchedule(
    String id, {
    required List<int> times,
    required CalendarDay? endDay,
  });

  Future<void> delete(String id);

  /// Answers for doses from [from] to [to], both days included.
  Stream<List<DoseLog>> watchLogs(CalendarDay from, CalendarDay to);

  /// Records the answer for a dose, replacing an earlier one.
  Future<void> setLog(
    String medicineId,
    CalendarDay day,
    int slot,
    DoseStatus status,
  );

  /// Removes the answer for a dose (it is "not answered" again).
  Future<void> clearLog(String medicineId, CalendarDay day, int slot);
}
