import 'package:flutter/material.dart';

/// The four tabs next to the centre AI button, in bar order.
enum ShellTab {
  home('Home', Icons.home_outlined, Icons.home),
  money(
    'Money',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
  ),
  time('Time', Icons.schedule_outlined, Icons.schedule),
  health('Health', Icons.favorite_border, Icons.favorite);

  const ShellTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
