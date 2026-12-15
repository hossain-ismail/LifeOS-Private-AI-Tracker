import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/meal.dart';
import '../domain/meal_use_cases.dart';

class MealDay {
  const MealDay(this.day, this.meals);
  final CalendarDay day;
  final List<Meal> meals;
}

/// State of the food log screen: the last month of meals, by day.
class MealsController extends GetxController {
  MealsController({
    required WatchMeals watchMeals,
    required UserContext context,
  }) : _watchMeals = watchMeals,
       _context = context;

  final WatchMeals _watchMeals;
  final UserContext _context;
  StreamSubscription<List<Meal>>? _subscription;

  static const int recentDays = 30;

  final RxList<Meal> meals = <Meal>[].obs;
  final RxBool loaded = false.obs;

  UserClock get clock => _context.clock.value;

  @override
  void onInit() {
    super.onInit();
    _listen();
    ever(_context.clock, (_) => _listen());
  }

  void _listen() {
    _subscription?.cancel();
    final today = clock.today();
    _subscription =
        _watchMeals(
          clock.startOfDay(today.addDays(-(recentDays - 1))),
          clock.startOfDay(today.addDays(1)),
        ).listen((list) {
          meals.assignAll(list);
          loaded.value = true;
        });
  }

  /// Meals grouped by the user's day, newest day first.
  List<MealDay> get days {
    final byDay = <CalendarDay, List<Meal>>{};
    for (final m in meals) {
      byDay.putIfAbsent(clock.dayOf(m.eatenAt), () => []).add(m);
    }
    final keys = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final d in keys) MealDay(d, byDay[d]!)];
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
