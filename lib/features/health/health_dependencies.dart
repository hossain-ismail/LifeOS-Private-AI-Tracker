import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/health_repository_impl.dart';
import 'data/meal_repository_impl.dart';
import 'domain/meal_repository.dart';
import 'domain/meal_use_cases.dart';
import 'domain/health_repository.dart';
import 'domain/health_use_cases.dart';

/// Creates the health objects once the database is open. Safe to call again.
void registerHealthDependencies(AppDatabase database) {
  if (Get.isRegistered<HealthRepository>()) return;
  final repository = HealthRepositoryImpl(database);
  Get.put<HealthRepository>(repository, permanent: true);
  DateTime now() => DateTime.now().toUtc();
  Get.put(WatchHealthRecords(repository), permanent: true);
  Get.put(WatchLatestHealth(repository), permanent: true);
  Get.put(AddHealthRecord(repository, now), permanent: true);
  Get.put(UpdateHealthRecord(repository, now), permanent: true);
  Get.put(DeleteHealthRecord(repository), permanent: true);

  final meals = MealRepositoryImpl(database);
  Get.put<MealRepository>(meals, permanent: true);
  Get.put(WatchMeals(meals), permanent: true);
  Get.put(WatchOwnFoods(meals), permanent: true);
  Get.put(AddMeal(meals, now), permanent: true);
  Get.put(UpdateMeal(meals, now), permanent: true);
  Get.put(DeleteMeal(meals), permanent: true);
}
