import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../finance/domain/transaction_use_cases.dart';
import '../../finance/presentation/user_context.dart';
import '../../health/domain/health_use_cases.dart';
import '../../time/domain/time_entry.dart';
import '../../time/domain/time_use_cases.dart';
import '../domain/goal.dart';
import '../domain/goal_math.dart';
import '../domain/goal_rules.dart';
import '../domain/goal_use_cases.dart';

/// A goal with how far it is in the period that holds today.
class GoalRow {
  const GoalRow(this.goal, this.status);
  final Goal goal;
  final GoalStatus status;
}

/// State of the Goals screen (S20). The progress of every goal is worked out
/// from the real records of its current day, week or month, and follows them
/// as they change. Nothing about progress is saved.
class GoalsController extends GetxController {
  GoalsController({
    required WatchGoals watchGoals,
    required UserContext context,
    WatchPeriodTotals? watchTotals,
    WatchTimeEntries? watchTime,
    WatchActivityCategories? watchCategories,
    WatchHealthRecords? watchHealth,
  }) : _watchGoals = watchGoals,
       _context = context,
       _watchTotals = watchTotals,
       _watchTime = watchTime,
       _watchCategories = watchCategories,
       _watchHealth = watchHealth;

  final WatchGoals _watchGoals;
  final UserContext _context;
  final WatchPeriodTotals? _watchTotals;
  final WatchTimeEntries? _watchTime;
  final WatchActivityCategories? _watchCategories;
  final WatchHealthRecords? _watchHealth;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Map<String, StreamSubscription<int>> _progress = {};

  final RxList<Goal> goals = <Goal>[].obs;
  final RxList<ActivityCategory> categories = <ActivityCategory>[].obs;

  /// What each goal has reached in its current period, by goal id.
  final RxMap<String, int> done = <String, int>{}.obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;

  @override
  void onInit() {
    super.onInit();
    _subscriptions.add(
      _watchGoals().listen((list) {
        goals.assignAll(list);
        loaded.value = true;
        _watchProgress();
      }),
    );
    final cats = _watchCategories?.call().listen(categories.assignAll);
    if (cats != null) _subscriptions.add(cats);
    // A new time zone or first day of the week moves the periods.
    ever(_context.clock, (_) => _watchProgress());
    ever(_context.weekStart, (_) => _watchProgress());
  }

  Stream<int>? _doneStream(Goal g) {
    final range = GoalRules.rangeOf(
      g.period,
      clock.today(),
      clock,
      weekStart: _context.weekStart.value,
    );
    switch (g.metric) {
      case GoalMetric.saving:
        return _watchTotals
            ?.call(fromUtc: range.startUtc, toUtc: range.endUtc)
            .map((t) => GoalMath.saved(t, g.currencyCode ?? ''));
      case GoalMetric.timeLogged:
        return _watchTime
            ?.call(range.start, range.endExclusive.addDays(-1))
            .map((e) => GoalMath.minutesLogged(e, categoryId: g.categoryId));
      case GoalMetric.sleep:
        return _watchHealth
            ?.call(range.startUtc, range.endUtc)
            .map(GoalMath.minutesSlept);
      case GoalMetric.exercise:
        return _watchHealth
            ?.call(range.startUtc, range.endUtc)
            .map(GoalMath.minutesExercised);
    }
  }

  void _watchProgress() {
    for (final s in _progress.values) {
      s.cancel();
    }
    _progress.clear();
    final ids = {for (final g in goals) g.id};
    done.removeWhere((id, _) => !ids.contains(id));
    for (final g in goals) {
      final stream = _doneStream(g);
      if (stream == null) continue;
      _progress[g.id] = stream.listen((v) => done[g.id] = v);
    }
  }

  // ---- what the screen shows ----------------------------------------------

  /// Goals with their progress. A goal whose data is not available (its
  /// part of the app is off) shows as nothing reached.
  List<GoalRow> get rows => [
    for (final g in goals)
      GoalRow(g, GoalStatus(target: g.target, done: done[g.id] ?? 0)),
  ];

  int get metCount => rows.where((r) => r.status.met).length;

  ActivityCategory? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  void onClose() {
    for (final s in _progress.values) {
      s.cancel();
    }
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
