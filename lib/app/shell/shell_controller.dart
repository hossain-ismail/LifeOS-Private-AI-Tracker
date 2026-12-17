import 'dart:async';

import 'package:get/get.dart';

import '../../features/ai/quickadd/domain/quick_add_service.dart';
import '../../features/profile/domain/app_module.dart';
import '../../features/profile/domain/user_profile.dart';
import '../routes/app_routes.dart';
import '../translations/strings.dart';
import 'shell_tab.dart';

/// What pressing back on the app frame led to.
enum BackAction { wentHome, askToClose }

/// Which tab is open, and which tabs exist. The tabs follow the modules in the
/// user's profile. No business logic lives here.
class ShellController extends GetxController {
  /// [profile] is the stream of the user's profile (see `WatchUserProfile`).
  /// Without one, all main modules are shown.
  ShellController({
    Stream<UserProfile?>? profile,
    Future<void> Function(UserProfile profile)? prepareFinance,
  }) : _profile = profile,
       _prepareFinance = prepareFinance,
       ready = (profile == null).obs;

  final Stream<UserProfile?>? _profile;

  /// Adds the starting account and categories the first time the app opens
  /// with a profile. Failing is not fatal: it is tried again next time.
  final Future<void> Function(UserProfile profile)? _prepareFinance;
  bool _financePrepared = false;
  StreamSubscription<UserProfile?>? _subscription;

  /// False until the first profile arrives, so the bar never flashes four
  /// tabs and then drops to two.
  final RxBool ready;

  final RxList<ShellTab> tabs = ShellTab.forModules(AppModule.defaults).obs;
  final Rx<ShellTab> currentTab = ShellTab.home.obs;

  @override
  void onInit() {
    super.onInit();
    _subscription = _profile?.listen(_onProfile);
  }

  void _onProfile(UserProfile? profile) {
    final modules = profile?.modules ?? AppModule.defaults;
    tabs.assignAll(ShellTab.forModules(modules));
    // If the open tab was switched off, fall back to Home.
    if (!tabs.contains(currentTab.value)) currentTab.value = ShellTab.home;
    ready.value = true;
    if (profile != null && !_financePrepared && _prepareFinance != null) {
      _financePrepared = true;
      unawaited(
        _prepareFinance(profile).catchError((Object _) {
          _financePrepared = false; // try again on the next profile change
        }),
      );
    }
  }

  /// Opens [tab]. A tab that is not on the bar is ignored.
  void select(ShellTab tab) {
    if (tabs.contains(tab)) currentTab.value = tab;
  }

  /// What the back button does on the app frame: from any other tab it goes
  /// Home; on Home it asks whether to close the app.
  BackAction onBack() {
    if (currentTab.value != ShellTab.home) {
      currentTab.value = ShellTab.home;
      return BackAction.wentHome;
    }
    return BackAction.askToClose;
  }

  /// Opens the assistant. If it could not start, the button only says it is
  /// coming.
  void onAiPressed() {
    if (Get.isRegistered<QuickAddService>()) {
      Get.toNamed<void>(AppRoutes.assistant);
      return;
    }
    Get.snackbar(Strings.aiAssistant.text, Strings.comingSoon.text);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
