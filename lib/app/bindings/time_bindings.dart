import 'package:get/get.dart';

import '../../features/finance/presentation/user_context.dart';
import '../../features/time/domain/time_entry.dart';
import '../../features/time/domain/time_use_cases.dart';
import '../../features/time/presentation/time_controller.dart';
import '../../features/time/domain/learning_goal.dart';
import '../../features/time/presentation/time_form_controller.dart';
import '../../features/time/presentation/time_reports_controller.dart';
import '../../shared/time/user_clock.dart';

TimeController makeTimeController() => TimeController(
  watchEntries: Get.find<WatchTimeEntries>(),
  watchCategories: Get.find<WatchActivityCategories>(),
  context: Get.find<UserContext>(),
);

/// The log screen gets a fresh controller when it opens. Which line to change
/// (or which day to start on) arrives as the route's arguments.
class TimeFormBinding extends Bindings {
  @override
  void dependencies() {
    final arguments = Get.arguments;
    final map = arguments is Map ? arguments : const {};
    Get.lazyPut<TimeFormController>(
      () => TimeFormController(
        addEntry: Get.find<AddTimeEntry>(),
        updateEntry: Get.find<UpdateTimeEntry>(),
        deleteEntry: Get.find<DeleteTimeEntry>(),
        addCategory: Get.find<AddActivityCategory>(),
        loadDay: Get.find<LoadDay>(),
        watchCategories: Get.find<WatchActivityCategories>(),
        watchTopics: Get.find<WatchTopics>(),
        context: Get.find<UserContext>(),
        editing: map['entry'] is TimeEntry ? map['entry'] as TimeEntry : null,
        initialDay: map['day'] is CalendarDay
            ? map['day'] as CalendarDay
            : null,
      ),
    );
  }
}

/// The reports screen gets a fresh controller each time it opens.
class TimeReportsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TimeReportsController>(
      () => TimeReportsController(
        watchEntries: Get.find<WatchTimeEntries>(),
        watchCategories: Get.find<WatchActivityCategories>(),
        watchGoal: Get.find<WatchLearningGoal>(),
        setGoal: Get.find<SetLearningGoal>(),
        context: Get.find<UserContext>(),
      ),
    );
  }
}
