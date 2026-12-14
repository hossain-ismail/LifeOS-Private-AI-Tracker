import 'package:flutter/material.dart';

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
  final IconData icon;
  final IconData selectedIcon;
}
