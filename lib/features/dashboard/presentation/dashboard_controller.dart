import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../finance/domain/transaction.dart';
import '../../finance/domain/transaction_use_cases.dart';
import '../../finance/presentation/user_context.dart';
import '../../health/domain/health_record.dart';
import '../../profile/domain/currency.dart';
import '../../health/domain/health_use_cases.dart';
import '../../time/domain/time_entry.dart';
import '../../time/domain/time_rules.dart';
import '../../time/domain/time_use_cases.dart';
import '../domain/dashboard_math.dart';

/// State of the Home dashboard (S04). Each card has its own stream, so a
/// change anywhere (an expense, a log, a record) shows here by itself. A card
/// whose feature is not registered simply stays empty.
class DashboardController extends GetxController {
  DashboardController({
    required UserContext context,
    WatchPeriodTotals? watchTotals,
    WatchTimeEntries? watchTime,
    WatchLatestHealth? watchLatest,
  }) : _context = context,
       _watchTotals = watchTotals,
       _watchTime = watchTime,
       _watchLatest = watchLatest;

  final UserContext _context;
  final WatchPeriodTotals? _watchTotals;
  final WatchTimeEntries? _watchTime;
  final WatchLatestHealth? _watchLatest;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<Object?>? _totalsSubscription;
  StreamSubscription<Object?>? _timeSubscription;

  final RxMap<String, PeriodTotals> todayTotals = <String, PeriodTotals>{}.obs;
  final RxList<TimeEntry> todayEntries = <TimeEntry>[].obs;
  final Rxn<SleepRecord> sleep = Rxn<SleepRecord>();

  UserClock get clock => _context.clock.value;
  Currency get currency => _context.currency.value;

  @override
  void onInit() {
    super.onInit();
    _listenToday();
    _subscriptions.add(
      (_watchLatest?.call() ??
              const Stream<Map<HealthKind, HealthRecord>>.empty())
          .listen((m) => sleep.value = m[HealthKind.sleep] as SleepRecord?),
    );
    ever(_context.clock, (_) => _listenToday());
  }

  void _listenToday() {
    _totalsSubscription?.cancel();
    _timeSubscription?.cancel();
    final today = clock.today();
    _totalsSubscription = _watchTotals
        ?.call(
          fromUtc: clock.startOfDay(today),
          toUtc: clock.startOfDay(today.addDays(1)),
        )
        .listen(todayTotals.assignAll);
    _timeSubscription = _watchTime
        ?.call(today, today)
        .listen(todayEntries.assignAll);
  }

  // ---- what the cards show -------------------------------------------------

  Greeting get greeting =>
      DashboardMath.greetingFor(clock.minutesOfDay(clock.now()) ~/ 60);

  /// Spent today in the user's own currency, in small units.
  int get spentTodayMinor =>
      DashboardMath.spentIn(todayTotals, _context.currency.value.code);

  int get loggedTodayMinutes => TimeRules.dayTotal(todayEntries);

  /// Last night's sleep, or null when there is none or it is too old.
  SleepRecord? get lastNight =>
      DashboardMath.lastNight(sleep.value, clock.now());

  @override
  void onClose() {
    _totalsSubscription?.cancel();
    _timeSubscription?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
