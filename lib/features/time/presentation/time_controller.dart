import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/time_entry.dart';
import '../domain/time_rules.dart';
import '../domain/time_use_cases.dart';

/// One category's part of the day: its lines and their total.
class TimeSection {
  const TimeSection(this.category, this.entries, this.minutes);

  final ActivityCategory category;
  final List<TimeEntry> entries;
  final int minutes;
}

/// State of the Time tab (S12): the day being looked at, what was logged on
/// it grouped by category, and the week's total. Sums and rules live in the
/// domain.
class TimeController extends GetxController {
  TimeController({
    required WatchTimeEntries watchEntries,
    required WatchActivityCategories watchCategories,
    required UserContext context,
  }) : _watchEntries = watchEntries,
       _watchCategories = watchCategories,
       _context = context;

  final WatchTimeEntries _watchEntries;
  final WatchActivityCategories _watchCategories;
  final UserContext _context;

  StreamSubscription<List<TimeEntry>>? _entriesSubscription;
  StreamSubscription<List<ActivityCategory>>? _categoriesSubscription;

  late final Rx<CalendarDay> day = _context.clock.value.today().obs;

  /// Everything logged in the week the day belongs to.
  final RxList<TimeEntry> weekEntries = <TimeEntry>[].obs;
  final RxList<ActivityCategory> categories = <ActivityCategory>[].obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;

  @override
  void onInit() {
    super.onInit();
    _categoriesSubscription = _watchCategories().listen(categories.assignAll);
    _listen();
    ever(day, (_) => _listen());
    ever(_context.weekStart, (_) => _listen());
    ever(_context.clock, (_) => _listen());
  }

  CalendarDay get weekFirst => day.value.startOfWeek(_context.weekStart.value);

  void _listen() {
    _entriesSubscription?.cancel();
    final first = weekFirst;
    _entriesSubscription = _watchEntries(first, first.addDays(6)).listen((
      list,
    ) {
      weekEntries.assignAll(list);
      loaded.value = true;
    });
  }

  // ---- what the user can do ------------------------------------------------

  bool get canGoNext => day.value.compareTo(clock.today()) < 0;

  void previousDay() => day.value = day.value.addDays(-1);

  void nextDay() {
    if (canGoNext) day.value = day.value.addDays(1);
  }

  // ---- what the screen shows ----------------------------------------------

  List<TimeEntry> get dayEntries => [
    for (final e in weekEntries)
      if (e.day == day.value) e,
  ];

  int get dayMinutes => TimeRules.dayTotal(dayEntries);

  int get weekMinutes => TimeRules.dayTotal(weekEntries);

  ActivityCategory? categoryById(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The day's lines grouped by category, in the order of the category list;
  /// a category with nothing logged does not appear.
  List<TimeSection> get sections {
    final entries = dayEntries;
    return [
      for (final c in categories)
        if (entries.any((e) => e.categoryId == c.id))
          () {
            final own = [
              for (final e in entries)
                if (e.categoryId == c.id) e,
            ];
            return TimeSection(c, own, TimeRules.dayTotal(own));
          }(),
    ];
  }

  @override
  void onClose() {
    _entriesSubscription?.cancel();
    _categoriesSubscription?.cancel();
    super.onClose();
  }
}
