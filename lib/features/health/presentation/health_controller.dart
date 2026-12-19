import 'dart:async';

import 'package:get/get.dart';

import '../../../app/edition.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/health_math.dart';
import '../domain/health_record.dart';
import '../domain/health_use_cases.dart';

class HealthDay {
  const HealthDay(this.day, this.records);
  final CalendarDay day;
  final List<HealthRecord> records;
}

/// State of the Health tab (S15): the newest record of each kind, and the last
/// month of records by day.
class HealthController extends GetxController {
  HealthController({
    required WatchHealthRecords watchRecords,
    required WatchLatestHealth watchLatest,
    required UserContext context,
  }) : _watchRecords = watchRecords,
       _watchLatest = watchLatest,
       _context = context;

  final WatchHealthRecords _watchRecords;
  final WatchLatestHealth _watchLatest;
  final UserContext _context;

  /// How many days back the list goes.
  static const int recentDays = 30;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<List<HealthRecord>>? _recordsSubscription;

  final RxList<HealthRecord> records = <HealthRecord>[].obs;
  final RxMap<HealthKind, HealthRecord> latest =
      <HealthKind, HealthRecord>{}.obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;

  @override
  void onInit() {
    super.onInit();
    _subscriptions.add(
      _watchLatest().listen((m) {
        latest
          ..clear()
          ..addAll({
            for (final e in m.entries)
              if (Edition.allows(e.key)) e.key: e.value,
          });
      }),
    );
    _listen();
    ever(_context.clock, (_) => _listen());
  }

  void _listen() {
    _recordsSubscription?.cancel();
    final today = clock.today();
    final from = clock.startOfDay(today.addDays(-(recentDays - 1)));
    final to = clock.startOfDay(today.addDays(1));
    _recordsSubscription = _watchRecords(from, to).listen((list) {
      records.assignAll([
        for (final r in list)
          if (Edition.allows(r.kind)) r,
      ]);
      loaded.value = true;
    });
  }

  // ---- what the screen shows ----------------------------------------------

  /// Records grouped by the user's day, newest day first.
  List<HealthDay> get days {
    final byDay = <CalendarDay, List<HealthRecord>>{};
    for (final r in records) {
      byDay.putIfAbsent(clock.dayOf(r.recordedAt), () => []).add(r);
    }
    final keys = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final d in keys) HealthDay(d, byDay[d]!)];
  }

  int? get weightX100 =>
      (latest[HealthKind.weight] as MetricRecord?)?.valueX100;
  int? get heightX100 =>
      (latest[HealthKind.height] as MetricRecord?)?.valueX100;

  int? get bmiX100 => HealthMath.bmiX100(weightX100, heightX100);

  @override
  void onClose() {
    _recordsSubscription?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
