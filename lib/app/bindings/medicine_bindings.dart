import 'package:get/get.dart';

import '../../features/finance/presentation/user_context.dart';
import '../../features/health/domain/medicine.dart';
import '../../features/health/domain/medicine_use_cases.dart';
import '../../features/health/domain/reminder_sync.dart';
import '../../features/health/domain/reminders.dart';
import '../../features/health/presentation/medicine_form_controller.dart';
import '../../features/health/presentation/medicines_controller.dart';

MedicinesController makeMedicinesController() => MedicinesController(
  watchMedicines: Get.find<WatchMedicines>(),
  watchLogs: Get.find<WatchDoseLogs>(),
  answerDose: Get.find<AnswerDose>(),
  stopMedicine: Get.find<StopMedicine>(),
  context: Get.find<UserContext>(),
  reminders: Get.isRegistered<ReminderSync>() ? Get.find<ReminderSync>() : null,
);

class MedicinesBinding extends Bindings {
  @override
  void dependencies() {
    // The Health tab's card and this screen share one controller.
    if (Get.isRegistered<MedicinesController>()) return;
    Get.lazyPut<MedicinesController>(makeMedicinesController);
  }
}

class MedicineFormBinding extends Bindings {
  @override
  void dependencies() {
    final a = Get.arguments;
    final medicine = a is Map && a['medicine'] is Medicine
        ? a['medicine'] as Medicine
        : null;
    Get.lazyPut<MedicineFormController>(
      () => MedicineFormController(
        addMedicine: Get.find<AddMedicine>(),
        changeMedicine: Get.find<ChangeMedicine>(),
        stopMedicine: Get.find<StopMedicine>(),
        context: Get.find<UserContext>(),
        scheduler: Get.isRegistered<ReminderScheduler>()
            ? Get.find<ReminderScheduler>()
            : null,
        reminders: Get.isRegistered<ReminderSync>()
            ? Get.find<ReminderSync>()
            : null,
        editing: medicine,
      ),
    );
  }
}
