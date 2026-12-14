import 'package:flutter/material.dart';

import '../../features/profile/domain/app_module.dart';
import '../translations/app_string.dart';
import '../translations/strings.dart';

/// The four tabs next to the centre AI button, in bar order.
enum ShellTab {
  home(Strings.tabHome, Icons.home_outlined, Icons.home),
  money(
    Strings.moduleMoney,
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
  ),
  time(Strings.moduleTime, Icons.schedule_outlined, Icons.schedule),
  health(Strings.moduleHealth, Icons.favorite_border, Icons.favorite);

  const ShellTab(this.title, this.icon, this.selectedIcon);

  /// The tab's name, in the language the app is using.
  final AppString title;

  /// The tabs to show for the modules the user switched on: Home always, then
  /// Money, Time and Health in that order if they are on. Medicines has no tab.
  static List<ShellTab> forModules(Set<AppModule> modules) => [
    home,
    if (modules.contains(AppModule.money)) money,
    if (modules.contains(AppModule.time)) time,
    if (modules.contains(AppModule.health)) health,
  ];
  final IconData icon;
  final IconData selectedIcon;
}
