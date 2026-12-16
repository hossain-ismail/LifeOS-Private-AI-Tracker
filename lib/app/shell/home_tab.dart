import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/layout/scale.dart';
import '../routes/app_routes.dart';
import '../translations/strings.dart';
import '../../features/dashboard/presentation/dashboard_controller.dart';
import '../../features/dashboard/presentation/dashboard_view.dart';
import 'placeholder_tab.dart';
import 'shell_tab.dart';

/// The Home tab: the dashboard (once its objects exist; the placeholder
/// before that), with a settings button at the top right, where Settings is
/// reached from.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settings = _SettingsButton(scheme: scheme);
    if (Get.isRegistered<DashboardController>()) {
      return DashboardView(trailing: settings);
    }
    return Stack(
      children: [
        const PlaceholderTab(tab: ShellTab.home),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: SafeArea(
            child: Padding(padding: EdgeInsets.all(8.w), child: settings),
          ),
        ),
      ],
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.scheme});

  final ColorScheme scheme;

  Widget get _gear =>
      Icon(Icons.settings_outlined, size: 20.w, color: scheme.onSurface);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: Strings.settingsLabel.text,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => Get.toNamed<void>(AppRoutes.settings),
        radius: 26.w,
        child: SizedBox(
          width: tapSize(),
          height: tapSize(),
          child: Center(
            child: Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: scheme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outline),
              ),
              // The user's initial, as in the design; a gear without a name.
              child: Get.isRegistered<DashboardController>()
                  ? Obx(() {
                      final name = Get.find<DashboardController>().name.value;
                      if (name.isEmpty) return _gear;
                      return Center(
                        child: Text(
                          name.characters.first.toUpperCase(),
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      );
                    })
                  : _gear,
            ),
          ),
        ),
      ),
    );
  }
}
