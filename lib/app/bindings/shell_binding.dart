import 'package:get/get.dart';

import '../../features/profile/domain/profile_use_cases.dart';
import '../shell/shell_controller.dart';

/// Says which objects the shell needs. GetX creates them when the page opens
/// and disposes them when it closes.
class ShellBinding extends Bindings {
  @override
  void dependencies() {
    // The tabs follow the user's modules. Before the profile objects exist
    // (they come with the open database) the shell shows every main module.
    Get.lazyPut<ShellController>(
      () => ShellController(
        profile: Get.isRegistered<WatchUserProfile>()
            ? Get.find<WatchUserProfile>()()
            : null,
      ),
    );
  }
}
