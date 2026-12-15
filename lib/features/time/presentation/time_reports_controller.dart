import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/learning_goal.dart';
import '../domain/time_entry.dart';
import '../domain/time_report_math.dart';
import '../domain/time_use_cases.dart';

/// State of the time reports screen (S14): the week being looked at, the
/// numbers worked out from the log, and the weekly learning goal. Sums and
/// rules live in the domain.
class TimeReportsController extends GetxController {
  TimeReportsController({
    required WatchTimeEntries watchEntries,
    required WatchActivityCategories watchCategories,
    required WatchLearningGoal watchGoal,
    required SetLearningGoal setGoal,
    required UserContext context,
  }) : _watchEntries = watchEntries,
       _watchCategories = watchCategories,
       _watchGoal = watchGoal,
       _setGoal = setGoal,
       _context = context;

  final WatchTimeEntries _watchEntries;
  final WatchActivityCategories _watchCategories;
  final WatchLearningGoal _watchGoal;
  final SetLearningGoal _setGoal;
  final UserContext _context;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<List<TimeEntry>>? _entriesSubscription;

  /// Any day inside the week being looked at (the week itself follows the
  /// user's first-day-of-week setting).
  late final Rx<CalendarDay> anchor = _context.clock.value.today().obs;

  final RxList<TimeEntry> entries = <TimeEntry>[].obs;
  final RxList<ActivityCategory> categories = <ActivityCategory>[].obs;

  /// The weekly learning goal in minutes; null when there is none.
  final Rxn<int> goal = Rxn<int>();
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;

  CalendarDay get weekFirst =>
      anchor.value.startOfWeek(_context.weekStart.value);
  CalendarDay get weekLast => weekFirst.addDays(6);

  @override
  void onInit() {
    super.onInit();
    _subscriptions
      ..add(_watchCategories().listen(categories.assignAll))
      ..add(_watchGoal().listen((minutes) => goal.value = minutes));
    _listen();
    ever(anchor, (_) => _listen());
    ever(_context.weekStart, (_) => _listen());
    ever(_context.clock, (_) => _listen());
  }

  void _listen() {
    _entriesSubscription?.cancel();
    // This week and the one before it, for the comparison.
    _entriesSubscription = _watchEntries(weekFirst.addDays(-7), weekLast)
        .listen((list) {
          entries.assignAll(list);
          loaded.value = true;
        });
  }

  // ---- what the user can do ------------------------------------------------

  CalendarDay get currentWeekFirst =>
      clock.today().startOfWeek(_context.weekStart.value);

  bool get canGoNext => weekFirst.compareTo(currentWeekFirst) < 0;

  void previousWeek() => anchor.value = weekFirst.addDays(-7);

  void nextWeek() {
    if (canGoNext) anchor.value = weekFirst.addDays(7);
  }

  /// Saves the goal, or removes it when [minutes] is null. Returns the
  /// problem to show, or null when it worked.
  Future<GoalError?> saveGoal(int? minutes) async {
    try {
      await _setGoal(minutes);
      return null;
    } on GoalException catch (e) {
      return e.error;
    }
  }

  // ---- what the screen shows ----------------------------------------------

  WeekReport get report => WeekReport.build(
    entries,
    weekFirst: weekFirst,
    categoryOrder: [for (final c in categories) c.id],
  );

  ActivityCategory? categoryById(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The built-in Learning category; the goal is about it.
  ActivityCategory? get learning {
    for (final c in categories) {
      if (c.systemKey == 'learning') return c;
    }
    return null;
  }

  /// Time spent learning in the week being looked at.
  int get learningMinutes {
    final id = learning?.id;
    if (id == null) return 0;
    for (final c in report.categories) {
      if (c.categoryId == id) return c.minutes;
    }
    return 0;
  }

  GoalProgress? get goalProgress {
    final minutes = goal.value;
    if (minutes == null) return null;
    return GoalProgress(goalMinutes: minutes, doneMinutes: learningMinutes);
  }

  @override
  void onClose() {
    _entriesSubscription?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
