import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/medicine.dart';
import '../domain/medicine_rules.dart';
import '../domain/medicine_use_cases.dart';
import '../domain/reminder_sync.dart';

/// A planned dose with how it stands now.
class DoseRow {
  const DoseRow(this.dose, this.state);
  final Dose dose;
  final DoseState state;
}

/// State of the Medicines screen (S17): today's doses with Taken / Skip, how
/// regularly doses were taken over the last 30 days, and the medicine list.
/// "Missed" is worked out from the clock each time, never saved.
class MedicinesController extends GetxController {
  MedicinesController({
    required WatchMedicines watchMedicines,
    required WatchDoseLogs watchLogs,
    required AnswerDose answerDose,
    required StopMedicine stopMedicine,
    required UserContext context,
    ReminderSync? reminders,
  }) : _watchMedicines = watchMedicines,
       _watchLogs = watchLogs,
       _answerDose = answerDose,
       _stopMedicine = stopMedicine,
       _context = context,
       _reminders = reminders;

  final WatchMedicines _watchMedicines;
  final WatchDoseLogs _watchLogs;
  final AnswerDose _answerDose;
  final StopMedicine _stopMedicine;
  final UserContext _context;
  final ReminderSync? _reminders;

  /// Days the regularity looks back over (today included).
  static const int adherenceDays = 30;

  final List<StreamSubscription<Object?>> _subscriptions = [];

  final RxList<Medicine> medicines = <Medicine>[].obs;
  final RxList<DoseLog> logs = <DoseLog>[].obs;
  final RxBool loaded = false.obs;

  /// Bumped when the clock should be read again (the screen does it each
  /// minute while it is open, so a dose turns from due to missed).
  final RxInt tick = 0.obs;

  UserClock get clock => _context.clock.value;

  @override
  void onInit() {
    super.onInit();
    _subscriptions.add(
      _watchMedicines().listen((list) {
        medicines.assignAll(list);
        loaded.value = true;
      }),
    );
    _listenLogs();
    ever(_context.clock, (_) => _listenLogs());
    // Plan the reminders again (a new day, or a new language).
    unawaited(_reminders?.resync());
  }

  StreamSubscription<List<DoseLog>>? _logSubscription;

  void _listenLogs() {
    _logSubscription?.cancel();
    final today = clock.today();
    _logSubscription = _watchLogs(
      today.addDays(-(adherenceDays - 1)),
      today,
    ).listen(logs.assignAll);
  }

  // ---- what the screen shows ----------------------------------------------

  DoseState _stateOf(Dose d) {
    // Read first, always: GetX needs every Obx to read an observable.
    tick.value;
    return MedicineRules.stateOf(
      d,
      logs,
      clock.momentAt(d.day, d.slot),
      clock.now(),
    );
  }

  /// Today's doses, earliest first.
  List<DoseRow> get today {
    final day = clock.today();
    return [
      for (final d in MedicineRules.dosesOn(medicines, day))
        DoseRow(d, _stateOf(d)),
    ];
  }

  /// "2 of 3 taken today", or null when nothing is planned.
  ({int done, int total})? get todaySummary {
    final rows = today;
    if (rows.isEmpty) return null;
    return (
      done: rows.where((r) => r.state == DoseState.taken).length,
      total: rows.length,
    );
  }

  /// Regularity over the last 30 days: every dose planned on those days whose
  /// time and grace have passed.
  Adherence get adherence {
    final end = clock.today();
    final states = <DoseState>[];
    for (var i = 0; i < adherenceDays; i++) {
      final day = end.addDays(-i);
      for (final d in MedicineRules.dosesOn(medicines, day)) {
        states.add(_stateOf(d));
      }
    }
    return Adherence.of(states);
  }

  /// Medicines still being taken (or yet to start), for the list.
  List<Medicine> get current {
    final today = clock.today();
    return [
      for (final m in medicines)
        if (m.endDay == null || m.endDay!.compareTo(today) >= 0) m,
    ];
  }

  // ---- what the user can do ------------------------------------------------

  Future<void> take(Dose d) => _answerDose(d, DoseStatus.taken);
  Future<void> skip(Dose d) => _answerDose(d, DoseStatus.skipped);
  Future<void> undo(Dose d) => _answerDose.clear(d);

  Future<void> stop(Medicine m) => _stopMedicine(m.id, today: clock.today());

  @override
  void onClose() {
    _logSubscription?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
