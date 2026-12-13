import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'ai_fab.dart';
import 'app_bottom_bar.dart';
import 'placeholder_tab.dart';
import 'shell_controller.dart';
import 'shell_tab.dart';

/// The app frame: the open tab above, the bottom bar below.
class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        // IndexedStack keeps every tab alive, so scroll position and half
        // filled forms are not lost when the user switches tabs.
        body: IndexedStack(
          index: controller.currentTab.value.index,
          children: [
            for (final tab in ShellTab.values) PlaceholderTab(tab: tab),
          ],
        ),
        floatingActionButton: AiFab(onPressed: controller.onAiPressed),
        floatingActionButtonLocation: const AiFabLocation(),
        bottomNavigationBar: AppBottomBar(
          current: controller.currentTab.value,
          onSelected: controller.select,
        ),
      ),
    );
  }
}
