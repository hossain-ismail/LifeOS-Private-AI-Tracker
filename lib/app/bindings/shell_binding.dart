import 'package:get/get.dart';

import '../shell/shell_controller.dart';

/// Says which objects the shell needs. GetX creates them when the page opens
/// and disposes them when it closes.
class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ShellController>(ShellController.new);
  }
}
