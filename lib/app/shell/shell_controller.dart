import 'package:get/get.dart';

import '../translations/strings.dart';
import 'shell_tab.dart';

/// Holds only which tab is open. No business logic lives here.
class ShellController extends GetxController {
  final Rx<ShellTab> currentTab = ShellTab.home.obs;

  void select(ShellTab tab) => currentTab.value = tab;

  /// The AI assistant arrives with F15. Until then the centre button only
  /// tells the user it is coming.
  void onAiPressed() {
    Get.snackbar(Strings.aiAssistant.text, Strings.comingSoon.text);
  }
}
