import 'package:get/get.dart';

import '../../features/finance/presentation/user_context.dart';
import '../edition.dart';
import '../../features/health/domain/health_record.dart';
import '../../features/health/domain/health_use_cases.dart';
import '../../features/health/presentation/health_charts_controller.dart';
import '../../features/health/presentation/health_controller.dart';
import '../../features/health/presentation/health_form_controller.dart';

HealthController makeHealthController() => HealthController(
  watchRecords: Get.find<WatchHealthRecords>(),
  watchLatest: Get.find<WatchLatestHealth>(),
  context: Get.find<UserContext>(),
);

/// The form gets a fresh controller each time it opens. Which kind to add, or
/// which record to change, arrives as the route's arguments.
class HealthFormBinding extends Bindings {
  @override
  void dependencies() {
    final arguments = Get.arguments;
    final map = arguments is Map ? arguments : const {};
    final record = map['record'] is HealthRecord
        ? map['record'] as HealthRecord
        : null;
    final asked = map['kind'] is HealthKind ? map['kind'] as HealthKind : null;
    final kind =
        record?.kind ??
        (asked != null && Edition.allows(asked) ? asked : Edition.firstKind);
    Get.lazyPut<HealthFormController>(
      () => HealthFormController(
        kind: kind,
        editing: record,
        addRecord: Get.find<AddHealthRecord>(),
        updateRecord: Get.find<UpdateHealthRecord>(),
        deleteRecord: Get.find<DeleteHealthRecord>(),
        context: Get.find<UserContext>(),
      ),
    );
  }
}

/// The charts screen gets a fresh controller each time it opens.
class HealthChartsBinding extends Bindings {
  @override
  void dependencies() {
    final arguments = Get.arguments;
    final kind = arguments is Map && arguments['kind'] is HealthKind
        ? arguments['kind'] as HealthKind
        : Edition.firstKind;
    Get.lazyPut<HealthChartsController>(
      () => HealthChartsController(
        watchRecords: Get.find<WatchHealthRecords>(),
        context: Get.find<UserContext>(),
        initialKind: kind,
      ),
    );
  }
}
