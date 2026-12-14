import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/layout/scale.dart';
import '../../shared/widgets/content_width.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/soft_card.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../translations/strings.dart';

/// S23: where the user reaches the things they can set up. More rows arrive
/// with later features (profile, backup...).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            PageHeader(
              title: Strings.settingsTitle.text,
              subtitle: Strings.settingsSubtitle.text,
            ),
            SizedBox(height: 14.w),
            SoftCard(
              child: Column(
                children: [
                  RowTile(
                    icon: Icons.account_balance_wallet_outlined,
                    color: AppColors.money,
                    title: Strings.settingsAccounts.text,
                    subtitle: Strings.settingsAccountsDesc.text,
                    trailing: _chevron(scheme),
                    onTap: () => Get.toNamed<void>(AppRoutes.accounts),
                  ),
                  Divider(height: 1, color: scheme.outline),
                  RowTile(
                    icon: Icons.category_outlined,
                    color: AppColors.indigo,
                    title: Strings.settingsCategories.text,
                    subtitle: Strings.settingsCategoriesDesc.text,
                    trailing: _chevron(scheme),
                    onTap: () => Get.toNamed<void>(AppRoutes.categories),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chevron(ColorScheme scheme) =>
      Icon(Icons.chevron_right, size: 20.w, color: scheme.onSurfaceVariant);
}
