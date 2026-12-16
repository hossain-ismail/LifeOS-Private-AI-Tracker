import 'package:get/get.dart';

import '../../features/finance/domain/transaction_use_cases.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/goals/domain/goal.dart';
import '../../features/goals/domain/goal_use_cases.dart';
import '../../features/goals/presentation/goal_form_controller.dart';
import '../../features/goals/presentation/goals_controller.dart';
import '../../features/health/domain/health_use_cases.dart';
import '../../features/time/domain/time_use_cases.dart';
import '../shell/shell_controller.dart';
import '../shell/shell_tab.dart';

GoalsController makeGoalsController() => GoalsController(
  watchGoals: Get.find<WatchGoals>(),
  context: Get.find<UserContext>(),
  watchTotals: Get.isRegistered<WatchPeriodTotals>()
      ? Get.find<WatchPeriodTotals>()
      : null,
  watchTime: Get.isRegistered<WatchTimeEntries>()
      ? Get.find<WatchTimeEntries>()
      : null,
  watchCategories: Get.isRegistered<WatchActivityCategories>()
      ? Get.find<WatchActivityCategories>()
      : null,
  watchHealth: Get.isRegistered<WatchHealthRecords>()
      ? Get.find<WatchHealthRecords>()
      : null,
);

class GoalsBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<GoalsController>()) return;
    Get.lazyPut<GoalsController>(makeGoalsController);
  }
}

/// The kinds of goal the user can set: those whose part of the app is on.
List<GoalMetric> availableGoalMetrics() {
  final tabs = Get.isRegistered<ShellController>()
      ? Get.find<ShellController>().tabs.toList()
      : ShellTab.values;
  return [
    if (tabs.contains(ShellTab.money)) GoalMetric.saving,
    if (tabs.contains(ShellTab.time)) GoalMetric.timeLogged,
    if (tabs.contains(ShellTab.health)) ...[
      GoalMetric.sleep,
      GoalMetric.exercise,
    ],
  ];
}

class GoalFormBinding extends Bindings {
  @override
  void dependencies() {
    final a = Get.arguments;
    final goal = a is Map && a['goal'] is Goal ? a['goal'] as Goal : null;
    Get.lazyPut<GoalFormController>(
      () => GoalFormController(
        addGoal: Get.find<AddGoal>(),
        changeTarget: Get.find<ChangeGoalTarget>(),
        deleteGoal: Get.find<DeleteGoal>(),
        context: Get.find<UserContext>(),
        availableMetrics: availableGoalMetrics(),
        categoriesStream: Get.isRegistered<WatchActivityCategories>()
            ? Get.find<WatchActivityCategories>()()
            : null,
        editing: goal,
      ),
    );
  }
}
