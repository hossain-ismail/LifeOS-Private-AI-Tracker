import '../../../shared/time/user_clock.dart';
import 'medicine.dart';
import 'medicine_repository.dart';
import 'medicine_rules.dart';

class WatchMedicines {
  const WatchMedicines(this._repository);
  final MedicineRepository _repository;

  Stream<List<Medicine>> call() => _repository.watchAll();
}

class WatchDoseLogs {
  const WatchDoseLogs(this._repository);
  final MedicineRepository _repository;

  Stream<List<DoseLog>> call(CalendarDay from, CalendarDay to) =>
      _repository.watchLogs(from, to);
}

MedicineDraft _tidy(MedicineDraft d) => MedicineDraft(
  name: MedicineRules.normalize(d.name),
  dose: MedicineRules.normalize(d.dose),
  times: MedicineRules.tidyTimes(d.times),
  food: d.food,
  startDay: d.startDay,
  endDay: d.endDay,
  remind: d.remind,
);

class AddMedicine {
  const AddMedicine(this._repository);
  final MedicineRepository _repository;

  Future<Medicine> call(MedicineDraft draft) async {
    final problem = MedicineRules.problem(draft);
    if (problem != null) throw MedicineException(problem);
    return _repository.add(_tidy(draft));
  }
}

/// Changes a medicine. Name, dose, food and the reminder change in place.
/// A change of times or last day takes effect from [today]: if the medicine
/// has already been taken, the old one is ended yesterday and a new one
/// starts today, so past days keep what was planned then.
class ChangeMedicine {
  const ChangeMedicine(this._repository);
  final MedicineRepository _repository;

  Future<void> call(
    String id,
    MedicineDraft draft, {
    required CalendarDay today,
  }) async {
    final problem = MedicineRules.problem(draft);
    if (problem != null) throw MedicineException(problem);
    final old = await _repository.byId(id);
    if (old == null) throw const MedicineException(MedicineError.notFound);
    final d = _tidy(draft);

    final sameSchedule = _same(old.times, d.times) && old.endDay == d.endDay;
    if (sameSchedule) {
      await _repository.updateDetails(
        id,
        name: d.name,
        dose: d.dose,
        food: d.food,
        remind: d.remind,
      );
      return;
    }
    if (old.startDay.compareTo(today) >= 0) {
      // Not taken before today: nothing in the past to protect.
      await _repository.updateDetails(
        id,
        name: d.name,
        dose: d.dose,
        food: d.food,
        remind: d.remind,
      );
      await _repository.updateSchedule(id, times: d.times, endDay: d.endDay);
      return;
    }
    await _repository.setEndDay(id, today.addDays(-1));
    await _repository.add(
      MedicineDraft(
        name: d.name,
        dose: d.dose,
        times: d.times,
        food: d.food,
        startDay: today,
        endDay: d.endDay,
        remind: d.remind,
      ),
    );
  }

  static bool _same(List<int> a, List<int> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((e) => e);
}

/// Stops a medicine from [today] on. One that never started is removed.
class StopMedicine {
  const StopMedicine(this._repository);
  final MedicineRepository _repository;

  Future<void> call(String id, {required CalendarDay today}) async {
    final m = await _repository.byId(id);
    if (m == null) throw const MedicineException(MedicineError.notFound);
    if (m.startDay.compareTo(today) > 0) {
      await _repository.delete(id);
    } else {
      await _repository.setEndDay(id, today.addDays(-1));
    }
  }
}

class AnswerDose {
  const AnswerDose(this._repository);
  final MedicineRepository _repository;

  Future<void> call(Dose dose, DoseStatus status) =>
      _repository.setLog(dose.medicine.id, dose.day, dose.slot, status);

  Future<void> clear(Dose dose) =>
      _repository.clearLog(dose.medicine.id, dose.day, dose.slot);
}
