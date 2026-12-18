import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'ai_fab.dart';
import '../../features/ai/models/presentation/ai_status_widgets.dart';
import '../theme/app_colors.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../translations/strings.dart';
import '../../core/layout/window_size.dart';
import 'app_bottom_bar.dart';
import 'app_side_rail.dart';
import '../../features/finance/presentation/money_controller.dart';
import '../../features/finance/presentation/money_tab.dart';
import '../../features/health/presentation/health_controller.dart';
import '../../features/health/presentation/health_tab.dart';
import '../../features/time/presentation/time_controller.dart';
import '../../features/time/presentation/time_tab.dart';
import 'home_tab.dart';
import 'placeholder_tab.dart';
import 'shell_tab.dart';
import 'shell_controller.dart';

/// The app frame: the open tab, with the bottom bar below on a phone and the
/// rail at the left on a wide screen.
class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // One Scaffold from the first frame, so the AI button never "glides"
      // from the default corner to the middle when the profile arrives.
      // Until the profile is there the page is empty, so the bar never flashes
      // four tabs and then drops to two.
      final ready = controller.ready.value;
      final tabs = controller.tabs.toList();
      final current = controller.currentTab.value;
      final wide = context.windowSize.isWide;

      // IndexedStack keeps every tab alive, so scroll position and half
      // filled forms are not lost when the user switches tabs. The key keeps
      // a tab's state when other tabs appear or disappear.
      final content = ready
          ? IndexedStack(
              index: tabs.contains(current) ? tabs.indexOf(current) : 0,
              children: [
                for (final tab in tabs)
                  switch (tab) {
                    ShellTab.home => HomeTab(key: ValueKey(tab)),
                    // The Money tab needs its state; it exists once the finance
                    // objects do (always, in the real app, after startup).
                    ShellTab.money when Get.isRegistered<MoneyController>() =>
                      MoneyTab(key: ValueKey(tab)),
                    ShellTab.time when Get.isRegistered<TimeController>() =>
                      TimeTab(key: ValueKey(tab)),
                    ShellTab.health when Get.isRegistered<HealthController>() =>
                      HealthTab(key: ValueKey(tab)),
                    _ => PlaceholderTab(key: ValueKey(tab), tab: tab),
                  },
              ],
            )
          : const SizedBox.shrink();

      return AiSetupGate(
        child: PopScope(
          // Back never closes the app by itself: it goes Home first, then asks.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) => _onBack(context),
          child: Scaffold(
            // Wide: the rail at the left. The keyed Expanded keeps the open tab's
            // state when the screen is turned and the layout changes.
            body: wide && ready
                ? Row(
                    // The rail runs the full height of the screen.
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppSideRail(
                        tabs: tabs,
                        current: current,
                        onSelected: controller.select,
                        onAiPressed: controller.onAiPressed,
                      ),
                      Expanded(key: const ValueKey('content'), child: content),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(key: const ValueKey('content'), child: content),
                    ],
                  ),
            floatingActionButton: ready && !wide
                ? AiFab(onPressed: controller.onAiPressed)
                : null,
            floatingActionButtonLocation: const AiFabLocation(),
            bottomNavigationBar: ready && !wide
                ? AppBottomBar(
                    tabs: tabs,
                    current: current,
                    onSelected: controller.select,
                  )
                : null,
          ),
        ),
      );
    });
  }

  Future<void> _onBack(BuildContext context) async {
    if (controller.onBack() == BackAction.wentHome) return;
    final close = await showConfirmDialog(
      context,
      icon: Icons.logout_rounded,
      color: AppColors.danger,
      title: Strings.exitTitle.text,
      body: Strings.exitBody.text,
      cancelLabel: Strings.exitStay.text,
      confirmLabel: Strings.exitConfirm.text,
    );
    if (close == true) await SystemNavigator.pop();
  }
}
