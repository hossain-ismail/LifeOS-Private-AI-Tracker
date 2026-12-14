import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'ai_fab.dart';
import 'app_bottom_bar.dart';
import 'placeholder_tab.dart';
import 'shell_controller.dart';

/// The app frame: the open tab above, the bottom bar below.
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

      return Scaffold(
        // IndexedStack keeps every tab alive, so scroll position and half
        // filled forms are not lost when the user switches tabs. The key keeps
        // a tab's state when other tabs appear or disappear.
        body: ready
            ? IndexedStack(
                index: tabs.contains(current) ? tabs.indexOf(current) : 0,
                children: [
                  for (final tab in tabs)
                    PlaceholderTab(key: ValueKey(tab), tab: tab),
                ],
              )
            : const SizedBox.shrink(),
        floatingActionButton: ready
            ? AiFab(onPressed: controller.onAiPressed)
            : null,
        floatingActionButtonLocation: const AiFabLocation(),
        bottomNavigationBar: ready
            ? AppBottomBar(
                tabs: tabs,
                current: current,
                onSelected: controller.select,
              )
            : null,
      );
    });
  }
}
