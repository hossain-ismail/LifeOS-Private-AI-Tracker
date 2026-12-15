import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/health_repository_impl.dart';
import '../../app/translations/strings.dart';
import '../finance/presentation/user_context.dart';
import 'data/local_reminder_scheduler.dart';
import 'data/meal_repository_impl.dart';
import 'data/medicine_repository_impl.dart';
import 'domain/medicine_repository.dart';
import 'domain/medicine_use_cases.dart';
import 'domain/reminder_sync.dart';
import 'domain/reminders.dart';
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

  final medicines = MedicineRepositoryImpl(database);
  Get.put<MedicineRepository>(medicines, permanent: true);
  Get.put(WatchMedicines(medicines), permanent: true);
  Get.put(WatchDoseLogs(medicines), permanent: true);
  Get.put(AddMedicine(medicines), permanent: true);
  Get.put(ChangeMedicine(medicines), permanent: true);
  Get.put(StopMedicine(medicines), permanent: true);
  Get.put(AnswerDose(medicines), permanent: true);

  // Reminders on the phone, kept in step with the medicine list.
  final context = Get.find<UserContext>();
  final scheduler = LocalReminderScheduler(
    timezoneId: () => context.clock.value.timezoneId,
    channelName: () => Strings.medChannelName.text,
    channelDescription: () => Strings.medChannelDesc.text,
  );
  Get.put<ReminderScheduler>(scheduler, permanent: true);
  final sync = ReminderSync(
    medicines: medicines.watchAll(),
    scheduler: scheduler,
    today: () => context.clock.value.today(),
    title: () => Strings.medReminderTitle.text,
    body: (m) => m.dose.isEmpty ? m.name : '${m.name} · ${m.dose}',
  )..start();
  Get.put<ReminderSync>(sync, permanent: true);
}
