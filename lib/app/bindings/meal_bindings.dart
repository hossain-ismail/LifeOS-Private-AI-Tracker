import 'package:get/get.dart';

import '../../features/finance/presentation/user_context.dart';
import '../../features/health/domain/meal.dart';
import '../../features/health/domain/meal_use_cases.dart';
import '../../features/health/presentation/meal_form_controller.dart';
import '../../features/health/presentation/meals_controller.dart';

class MealsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MealsController>(
      () => MealsController(
        watchMeals: Get.find<WatchMeals>(),
        context: Get.find<UserContext>(),
      ),
    );
  }
}

class MealFormBinding extends Bindings {
  @override
  void dependencies() {
    final a = Get.arguments;
    final meal = a is Map && a['meal'] is Meal ? a['meal'] as Meal : null;
    Get.lazyPut<MealFormController>(
      () => MealFormController(
        addMeal: Get.find<AddMeal>(),
        updateMeal: Get.find<UpdateMeal>(),
        deleteMeal: Get.find<DeleteMeal>(),
        watchOwnFoods: Get.find<WatchOwnFoods>(),
        context: Get.find<UserContext>(),
        editing: meal,
      ),
    );
  }
}
