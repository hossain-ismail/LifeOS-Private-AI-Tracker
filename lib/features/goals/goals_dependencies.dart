import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/goal_repository_impl.dart';
import 'domain/goal_repository.dart';
import 'domain/goal_use_cases.dart';

/// Creates the goals objects once the database is open. Safe to call again.
void registerGoalsDependencies(AppDatabase database) {
  if (Get.isRegistered<GoalRepository>()) return;
  final repository = GoalRepositoryImpl(database.goalDao);
  Get.put<GoalRepository>(repository, permanent: true);
  Get.put(WatchGoals(repository), permanent: true);
  Get.put(AddGoal(repository), permanent: true);
  Get.put(ChangeGoalTarget(repository), permanent: true);
  Get.put(DeleteGoal(repository), permanent: true);
}
