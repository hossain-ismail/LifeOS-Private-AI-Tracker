import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_repository.dart';
import 'package:lifeos/features/health/domain/meal.dart';
import 'package:lifeos/features/health/domain/meal_repository.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/medicine_repository.dart';
import 'package:lifeos/features/health/domain/reminders.dart';
import 'package:lifeos/shared/time/user_clock.dart';

HealthRecord _withId(HealthRecord r, String id) => switch (r) {
  BpRecord() => BpRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    systolic: r.systolic,
    diastolic: r.diastolic,
    pulse: r.pulse,
  ),
  GlucoseRecord() => GlucoseRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    valueX100: r.valueX100,
    unit: r.unit,
    context: r.context,
  ),
  MetricRecord() => MetricRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    metric: r.metric,
    valueX100: r.valueX100,
  ),
  SleepRecord() => SleepRecord(
    id: id,
    note: r.note,
    startAt: r.startAt,
    endAt: r.endAt,
    quality: r.quality,
  ),
  ExerciseRecord() => ExerciseRecord(
    id: id,
    recordedAt: r.recordedAt,
    note: r.note,
    activity: r.activity,
    minutes: r.minutes,
    intensity: r.intensity,
    distanceX100: r.distanceX100,
    caloriesGiven: r.caloriesGiven,
  ),
};

/// Health records kept in memory.
class FakeHealthRepository implements HealthRepository {
  FakeHealthRepository([List<HealthRecord>? start]) : _items = [...?start];

  /// A realistic month around 13 December 2026, 16:00 in Dhaka (10:00 UTC):
  /// today a BP reading, a weight, a walk and last night's sleep; yesterday
  /// a glucose reading; earlier a height, a heart rate and an older weight.
  factory FakeHealthRepository.sample() {
    final now = DateTime.utc(2026, 12, 13, 10);
    DateTime ago(Duration d) => now.subtract(d);
    return FakeHealthRepository([
      BpRecord(
        id: 'bp1',
        recordedAt: ago(const Duration(hours: 1)),
        note: null,
        systolic: 120,
        diastolic: 80,
        pulse: 72,
      ),
      MetricRecord(
        id: 'w1',
        recordedAt: ago(const Duration(hours: 3)),
        note: null,
        metric: HealthKind.weight,
        valueX100: 7250,
      ),
      ExerciseRecord(
        id: 'ex1',
        recordedAt: ago(const Duration(hours: 4)),
        note: null,
        activity: Activity.walking,
        minutes: 60,
        intensity: Intensity.moderate,
      ),
      SleepRecord(
        id: 's1',
        note: null,
        // Slept 23:30 to 07:00 in Dhaka (7h 30m), waking this morning.
        startAt: ago(const Duration(hours: 16, minutes: 30)),
        endAt: ago(const Duration(hours: 9)),
        quality: 4,
      ),
      GlucoseRecord(
        id: 'g1',
        recordedAt: ago(const Duration(days: 1, hours: 2)),
        note: null,
        valueX100: 9500,
        unit: GlucoseUnit.mgdl,
        context: GlucoseContext.fasting,
      ),
      MetricRecord(
        id: 'h1',
        recordedAt: ago(const Duration(days: 9)),
        note: null,
        metric: HealthKind.height,
        valueX100: 17500,
      ),
      MetricRecord(
        id: 'hr1',
        recordedAt: ago(const Duration(days: 5)),
        note: null,
        metric: HealthKind.heartRate,
        valueX100: 6800,
      ),
      MetricRecord(
        id: 'w0',
        recordedAt: ago(const Duration(days: 12)),
        note: null,
        metric: HealthKind.weight,
        valueX100: 7400,
      ),
    ]);
  }

  final List<HealthRecord> _items;
  final _changes = StreamController<void>.broadcast();

  bool failWrites = false;

  List<HealthRecord> get items => List.unmodifiable(_items);

  List<HealthRecord> _range(DateTime from, DateTime to) =>
      [
        for (final r in _items)
          if (!r.recordedAt.isBefore(from) && r.recordedAt.isBefore(to)) r,
      ]..sort((a, b) {
        final t = b.recordedAt.compareTo(a.recordedAt);
        return t != 0 ? t : a.id.compareTo(b.id);
      });

  Map<HealthKind, HealthRecord> _latest() {
    final out = <HealthKind, HealthRecord>{};
    for (final r in _items) {
      final cur = out[r.kind];
      if (cur == null || r.recordedAt.isAfter(cur.recordedAt)) out[r.kind] = r;
    }
    return out;
  }

  @override
  Stream<List<HealthRecord>> watchRange(DateTime from, DateTime to) async* {
    yield _range(from, to);
    await for (final _ in _changes.stream) {
      yield _range(from, to);
    }
  }

  @override
  Stream<Map<HealthKind, HealthRecord>> watchLatest() async* {
    yield _latest();
    await for (final _ in _changes.stream) {
      yield _latest();
    }
  }

  @override
  Future<HealthRecord?> byId(HealthKind kind, String id) async {
    for (final r in _items) {
      if (r.kind == kind && r.id == id) return r;
    }
    return null;
  }

  @override
  Future<HealthRecord> add(HealthRecord record) async {
    if (failWrites) throw StateError('database busy');
    final saved = _withId(record, newId());
    _items.add(saved);
    _changes.add(null);
    return saved;
  }

  @override
  Future<void> update(HealthRecord record) async {
    if (failWrites) throw StateError('database busy');
    final i = _items.indexWhere((r) => r.id == record.id);
    _items[i] = record;
    _changes.add(null);
  }

  @override
  Future<void> delete(HealthKind kind, String id) async {
    _items.removeWhere((r) => r.id == id && r.kind == kind);
    _changes.add(null);
  }
}

/// Meals kept in memory.
class FakeMealRepository implements MealRepository {
  FakeMealRepository([List<Meal>? start]) : _items = [...?start];

  /// Today (13 December 2026): breakfast of dal and roti, lunch of biryani
  /// and a soft drink; yesterday a snack of tea and a thing the user typed.
  factory FakeMealRepository.sample() {
    final now = DateTime.utc(2026, 12, 13, 10);
    Meal m(String id, Duration ago, MealType t, List<MealItem> items) => Meal(
      id: id,
      eatenAt: now.subtract(ago),
      type: t,
      amount: MealAmount.normal,
      items: items,
      note: null,
    );
    return FakeMealRepository([
      m('m1', const Duration(hours: 1), MealType.lunch, const [
        MealItem(name: 'Biryani', foodKey: 'biryani', tags: {FoodTag.highSalt}),
        MealItem(
          name: 'Soft drink',
          foodKey: 'soft_drink',
          tags: {FoodTag.highSugar},
        ),
      ]),
      m('m2', const Duration(hours: 5), MealType.breakfast, const [
        MealItem(name: 'Dal', foodKey: 'dal'),
        MealItem(name: 'Roti', foodKey: 'roti'),
      ]),
      m('m3', const Duration(days: 1, hours: 3), MealType.snack, const [
        MealItem(name: 'Tea', foodKey: 'tea'),
        MealItem(name: "Mum's pitha"),
      ]),
    ]);
  }

  final List<Meal> _items;
  final _changes = StreamController<void>.broadcast();
  bool failWrites = false;

  List<Meal> get items => List.unmodifiable(_items);

  List<Meal> _range(DateTime from, DateTime to) => [
    for (final m in _items)
      if (!m.eatenAt.isBefore(from) && m.eatenAt.isBefore(to)) m,
  ]..sort((a, b) => b.eatenAt.compareTo(a.eatenAt));

  @override
  Stream<List<Meal>> watchRange(DateTime from, DateTime to) async* {
    yield _range(from, to);
    await for (final _ in _changes.stream) {
      yield _range(from, to);
    }
  }

  @override
  Future<Meal?> byId(String id) async {
    for (final m in _items) {
      if (m.id == id) return m;
    }
    return null;
  }

  Meal _with(Meal m, String id) => Meal(
    id: id,
    eatenAt: m.eatenAt,
    type: m.type,
    amount: m.amount,
    items: m.items,
    note: m.note,
  );

  @override
  Future<Meal> add(Meal meal) async {
    if (failWrites) throw StateError('database busy');
    final saved = _with(meal, newId());
    _items.add(saved);
    _changes.add(null);
    return saved;
  }

  @override
  Future<void> update(Meal meal) async {
    if (failWrites) throw StateError('database busy');
    _items[_items.indexWhere((m) => m.id == meal.id)] = meal;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((m) => m.id == id);
    _changes.add(null);
  }

  @override
  Stream<List<String>> watchOwnFoods({int limit = 20}) async* {
    List<String> own() {
      final seen = <String>{};
      return [
        for (final m in _items)
          for (final i in m.items)
            if (i.foodKey == null && seen.add(i.name.toLowerCase())) i.name,
      ].take(limit).toList();
    }

    yield own();
    await for (final _ in _changes.stream) {
      yield own();
    }
  }
}

class FakeReminderScheduler implements ReminderScheduler {
  final List<List<Reminder>> calls = [];

  /// When set, `replaceAll` waits for it (a slow phone).
  Completer<void>? hold;
  bool allowed = true;
  bool fail = false;
  int asked = 0;

  /// When true, asking turns notifications on (the user taps Allow).
  bool grantWhenAsked = false;

  @override
  Future<bool> requestPermission() async {
    asked++;
    if (grantWhenAsked) allowed = true;
    return allowed;
  }

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    if (fail) throw StateError('refused');
    final wait = hold;
    if (wait != null) await wait.future;
    calls.add(reminders);
  }
}

/// Medicines and their answers kept in memory.
class FakeMedicineRepository implements MedicineRepository {
  FakeMedicineRepository([List<Medicine>? start, List<DoseLog>? logs])
    : _medicines = [...?start],
      _logs = [...?logs];

  /// Napa 08:00 and 21:00 after food, ongoing; Antacid 14:00 for 30 days.
  /// Both started 10 days before 13 December 2026.
  factory FakeMedicineRepository.sample() {
    const today = CalendarDay(2026, 12, 13);
    return FakeMedicineRepository([
      Medicine(
        id: 'm1',
        name: 'Napa',
        dose: '1 tablet',
        times: const [480, 1260],
        food: FoodRelation.after,
        startDay: today.addDays(-10),
        endDay: null,
        remind: true,
      ),
      Medicine(
        id: 'm2',
        name: 'Antacid',
        dose: '',
        times: const [840],
        food: FoodRelation.before,
        startDay: today.addDays(-10),
        endDay: today.addDays(19),
        remind: false,
      ),
    ]);
  }

  final List<Medicine> _medicines;
  final List<DoseLog> _logs;
  final _changes = StreamController<void>.broadcast();
  bool failWrites = false;

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<DoseLog> get logs => List.unmodifiable(_logs);

  @override
  Stream<List<Medicine>> watchAll() async* {
    yield medicines;
    await for (final _ in _changes.stream) {
      yield medicines;
    }
  }

  @override
  Future<List<Medicine>> getAll() async => medicines;

  @override
  Future<Medicine?> byId(String id) async {
    for (final m in _medicines) {
      if (m.id == id) return m;
    }
    return null;
  }

  @override
  Future<Medicine> add(MedicineDraft d) async {
    if (failWrites) throw StateError('database busy');
    final m = Medicine(
      id: newId(),
      name: d.name,
      dose: d.dose,
      times: d.times,
      food: d.food,
      startDay: d.startDay,
      endDay: d.endDay,
      remind: d.remind,
    );
    _medicines.add(m);
    _changes.add(null);
    return m;
  }

  void _replace(String id, Medicine Function(Medicine) f) {
    final i = _medicines.indexWhere((m) => m.id == id);
    _medicines[i] = f(_medicines[i]);
    _changes.add(null);
  }

  Medicine _copy(
    Medicine m, {
    String? name,
    String? dose,
    List<int>? times,
    FoodRelation? food,
    CalendarDay? endDay,
    bool setEnd = false,
    bool? remind,
  }) => Medicine(
    id: m.id,
    name: name ?? m.name,
    dose: dose ?? m.dose,
    times: times ?? m.times,
    food: food ?? m.food,
    startDay: m.startDay,
    endDay: setEnd ? endDay : m.endDay,
    remind: remind ?? m.remind,
  );

  @override
  Future<void> setEndDay(String id, CalendarDay? endDay) async =>
      _replace(id, (m) => _copy(m, endDay: endDay, setEnd: true));

  @override
  Future<void> updateDetails(
    String id, {
    required String name,
    required String dose,
    required FoodRelation food,
    required bool remind,
  }) async => _replace(
    id,
    (m) => _copy(m, name: name, dose: dose, food: food, remind: remind),
  );

  @override
  Future<void> updateSchedule(
    String id, {
    required List<int> times,
    required CalendarDay? endDay,
  }) async =>
      _replace(id, (m) => _copy(m, times: times, endDay: endDay, setEnd: true));

  @override
  Future<void> delete(String id) async {
    _medicines.removeWhere((m) => m.id == id);
    _logs.removeWhere((l) => l.medicineId == id);
    _changes.add(null);
  }

  @override
  Stream<List<DoseLog>> watchLogs(CalendarDay from, CalendarDay to) async* {
    List<DoseLog> range() => [
      for (final l in _logs)
        if (l.day.compareTo(from) >= 0 && l.day.compareTo(to) <= 0) l,
    ];
    yield range();
    await for (final _ in _changes.stream) {
      yield range();
    }
  }

  @override
  Future<void> setLog(
    String medicineId,
    CalendarDay day,
    int slot,
    DoseStatus status,
  ) async {
    _logs.removeWhere(
      (l) => l.medicineId == medicineId && l.day == day && l.slot == slot,
    );
    _logs.add(
      DoseLog(
        id: newId(),
        medicineId: medicineId,
        day: day,
        slot: slot,
        status: status,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> clearLog(String medicineId, CalendarDay day, int slot) async {
    _logs.removeWhere(
      (l) => l.medicineId == medicineId && l.day == day && l.slot == slot,
    );
    _changes.add(null);
  }
}
