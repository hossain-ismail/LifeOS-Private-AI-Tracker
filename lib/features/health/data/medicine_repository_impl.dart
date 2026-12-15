import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../../../shared/time/user_clock.dart';
import '../domain/medicine.dart';
import '../domain/medicine_repository.dart';

CalendarDay _day(String text) {
  final p = text.split('-').map(int.parse).toList();
  return CalendarDay(p[0], p[1], p[2]);
}

String _timesText(List<int> times) => times.join(',');

List<int> _timesOf(String text) => [
  for (final p in text.split(','))
    if (int.tryParse(p) != null) int.parse(p),
];

Medicine _medicine(MedicineRow r) => Medicine(
  id: r.id,
  name: r.name,
  dose: r.dose,
  times: _timesOf(r.times),
  food: r.food,
  startDay: _day(r.startDate),
  endDay: r.endDate == null ? null : _day(r.endDate!),
  remind: r.remind,
);

DoseLog _log(DoseLogRow r) => DoseLog(
  id: r.id,
  medicineId: r.medicineId,
  day: _day(r.logDate),
  slot: r.slotMin,
  status: r.status,
);

class MedicineRepositoryImpl implements MedicineRepository {
  MedicineRepositoryImpl(this._db);
  final AppDatabase _db;

  DateTime get _now => DateTime.now().toUtc();

  SimpleSelectStatement<$MedicinesTable, MedicineRow> get _alive =>
      _db.select(_db.medicines)
        ..where((m) => m.deletedAt.isNull())
        ..orderBy([
          (m) => OrderingTerm.asc(m.createdAt),
          (m) => OrderingTerm.asc(m.id),
        ]);

  @override
  Stream<List<Medicine>> watchAll() =>
      _alive.watch().map((rows) => rows.map(_medicine).toList());

  @override
  Future<List<Medicine>> getAll() async =>
      (await _alive.get()).map(_medicine).toList();

  @override
  Future<Medicine?> byId(String id) async {
    final r = await (_db.select(
      _db.medicines,
    )..where((m) => m.id.equals(id) & m.deletedAt.isNull())).getSingleOrNull();
    return r == null ? null : _medicine(r);
  }

  @override
  Future<Medicine> add(MedicineDraft d) async {
    final id = newId();
    await _db
        .into(_db.medicines)
        .insert(
          MedicinesCompanion.insert(
            id: Value(id),
            name: d.name,
            dose: Value(d.dose),
            times: _timesText(d.times),
            food: d.food,
            startDate: d.startDay.toString(),
            endDate: Value(d.endDay?.toString()),
            remind: Value(d.remind),
          ),
        );
    return (await byId(id))!;
  }

  Future<void> _write(String id, MedicinesCompanion c) => (_db.update(
    _db.medicines,
  )..where((m) => m.id.equals(id))).write(c.copyWith(updatedAt: Value(_now)));

  @override
  Future<void> setEndDay(String id, CalendarDay? endDay) =>
      _write(id, MedicinesCompanion(endDate: Value(endDay?.toString())));

  @override
  Future<void> updateDetails(
    String id, {
    required String name,
    required String dose,
    required FoodRelation food,
    required bool remind,
  }) => _write(
    id,
    MedicinesCompanion(
      name: Value(name),
      dose: Value(dose),
      food: Value(food),
      remind: Value(remind),
    ),
  );

  @override
  Future<void> updateSchedule(
    String id, {
    required List<int> times,
    required CalendarDay? endDay,
  }) => _write(
    id,
    MedicinesCompanion(
      times: Value(_timesText(times)),
      endDate: Value(endDay?.toString()),
    ),
  );

  @override
  Future<void> delete(String id) => _db.transaction(() async {
    await _write(id, MedicinesCompanion(deletedAt: Value(_now)));
    await (_db.update(
      _db.medicineLogs,
    )..where((l) => l.medicineId.equals(id) & l.deletedAt.isNull())).write(
      MedicineLogsCompanion(deletedAt: Value(_now), updatedAt: Value(_now)),
    );
  });

  @override
  Stream<List<DoseLog>> watchLogs(CalendarDay from, CalendarDay to) =>
      (_db.select(_db.medicineLogs)..where(
            (l) =>
                l.deletedAt.isNull() &
                l.logDate.isBiggerOrEqualValue(from.toString()) &
                l.logDate.isSmallerOrEqualValue(to.toString()),
          ))
          .watch()
          .map((rows) => rows.map(_log).toList());

  @override
  Future<void> setLog(
    String medicineId,
    CalendarDay day,
    int slot,
    DoseStatus status,
  ) => _db.transaction(() async {
    final existing =
        await (_db.select(_db.medicineLogs)..where(
              (l) =>
                  l.medicineId.equals(medicineId) &
                  l.logDate.equals(day.toString()) &
                  l.slotMin.equals(slot) &
                  l.deletedAt.isNull(),
            ))
            .get();
    if (existing.isEmpty) {
      await _db
          .into(_db.medicineLogs)
          .insert(
            MedicineLogsCompanion.insert(
              medicineId: medicineId,
              logDate: day.toString(),
              slotMin: slot,
              status: status,
              loggedAt: _now,
            ),
          );
    } else {
      await (_db.update(
        _db.medicineLogs,
      )..where((l) => l.id.equals(existing.first.id))).write(
        MedicineLogsCompanion(
          status: Value(status),
          loggedAt: Value(_now),
          updatedAt: Value(_now),
        ),
      );
    }
  });

  @override
  Future<void> clearLog(String medicineId, CalendarDay day, int slot) =>
      (_db.update(_db.medicineLogs)..where(
            (l) =>
                l.medicineId.equals(medicineId) &
                l.logDate.equals(day.toString()) &
                l.slotMin.equals(slot) &
                l.deletedAt.isNull(),
          ))
          .write(
            MedicineLogsCompanion(
              deletedAt: Value(_now),
              updatedAt: Value(_now),
            ),
          );
}
