import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import '../../shared/time/user_clock.dart';
import '../finance/presentation/user_context.dart';
import '../settings/domain/settings_repository.dart';
import 'data/time_repository_impl.dart';
import 'domain/learning_goal.dart';
import 'domain/time_repository.dart';
import 'domain/time_use_cases.dart';

/// Creates the time-log objects once the database is open. Needs the finance
/// objects' [UserContext] (the user's time zone), so call it after
/// `registerFinanceDependencies`. Safe to call again.
void registerTimeDependencies(AppDatabase database) {
  if (Get.isRegistered<TimeRepository>()) return;

  final entries = TimeRepositoryImpl(database.timeEntryDao);
  final categories = ActivityCategoryRepositoryImpl(database);
  Get.put<TimeRepository>(entries, permanent: true);
  Get.put<ActivityCategoryRepository>(categories, permanent: true);

  // "Today" in the user's own time zone, read when a line is saved.
  CalendarDay today() => Get.find<UserContext>().clock.value.today();

  Get.put(WatchTimeEntries(entries), permanent: true);
  Get.put(WatchTopics(entries), permanent: true);
  Get.put(WatchActivityCategories(categories), permanent: true);
  Get.put(LoadDay(entries), permanent: true);
  Get.put(EnsureTimeDefaults(categories), permanent: true);
  Get.put(AddTimeEntry(entries, categories, today), permanent: true);
  Get.put(UpdateTimeEntry(entries, categories, today), permanent: true);
  Get.put(DeleteTimeEntry(entries), permanent: true);
  Get.put(AddActivityCategory(categories), permanent: true);

  // The weekly learning goal is a small setting (settings come first).
  final settings = Get.find<SettingsRepository>();
  Get.put(WatchLearningGoal(settings), permanent: true);
  Get.put(SetLearningGoal(settings), permanent: true);
}
