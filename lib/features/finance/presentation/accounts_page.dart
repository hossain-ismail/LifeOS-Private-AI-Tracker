import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/account.dart';
import 'accounts_controller.dart';
import 'finance_labels.dart';

/// S09: the user's accounts, the totals, and a way to add or change one.
class AccountsPage extends GetView<AccountsController> {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            PageHeader(
              title: Strings.accountsTitle.text,
              subtitle: Strings.accountsSubtitle.text,
              trailing: _AddIconButton(
                label: Strings.accountsAdd.text,
                onTap: () => Get.toNamed<void>(AppRoutes.accountForm),
              ),
            ),
            SizedBox(height: 14.w),
            const _TotalCard(),
            SizedBox(height: 14.w),
            const _AccountList(),
            SizedBox(height: 16.w),
            FilledButton.icon(
              onPressed: () => Get.toNamed<void>(AppRoutes.accountForm),
              icon: const Icon(Icons.add),
              label: Text(Strings.accountsAdd.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddIconButton extends StatelessWidget {
  const _AddIconButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24.w,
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
              child: Icon(Icons.add, size: 20.w, color: scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

class _TotalCard extends GetView<AccountsController> {
  const _TotalCard();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final totals = controller.totals;
      if (totals.isEmpty) return const SizedBox.shrink();
      final main = totals.first;
      final others = totals.skip(1).toList();
      return Container(
        padding: EdgeInsets.all(22.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26.w),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF12211C), AppColors.primary],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 34.w,
              offset: Offset(0, 18.w),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.accountsTotal.withParams({'code': main.key.code}),
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
            SizedBox(height: 4.w),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                NumberText.money(main.value, main.key, language: language),
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            for (final other in others)
              Padding(
                padding: EdgeInsets.only(top: 6.w),
                child: Text(
                  '${Strings.accountsAlso.text}: '
                  '${NumberText.money(other.value, other.key, language: language)} '
                  '${other.key.code}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _AccountList extends GetView<AccountsController> {
  const _AccountList();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (!controller.loaded.value) return const SizedBox.shrink();
      final active = controller.active;
      final archived = controller.archived;
      if (active.isEmpty && archived.isEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 24.w),
          child: Center(
            child: Text(
              Strings.accountsEmpty.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (active.isNotEmpty) _Group(accounts: active),
          if (archived.isNotEmpty) ...[
            SizedBox(height: 16.w),
            Padding(
              padding: EdgeInsets.only(left: 4.w, bottom: 8.w),
              child: Text(
                Strings.accountsArchived.text,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            _Group(accounts: archived, dimmed: true),
          ],
        ],
      );
    });
  }
}

class _Group extends GetView<AccountsController> {
  const _Group({required this.accounts, this.dimmed = false});

  final List<Account> accounts;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return SoftCard(
      child: Column(
        children: [
          for (var i = 0; i < accounts.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outline),
            RowTile(
              dimmed: dimmed,
              icon: accountTypeIcon(accounts[i].type),
              color: accountTypeColor(accounts[i].type),
              title: accounts[i].name,
              subtitle:
                  '${accountTypeLabel(accounts[i].type).text}'
                  '${accounts[i].currency.code == _homeCode ? '' : ' · ${accounts[i].currency.code}'}',
              trailing: Text(
                NumberText.money(
                  controller.balanceOf(accounts[i]),
                  accounts[i].currency,
                  language: language,
                ),
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              onTap: () => Get.toNamed<void>(
                AppRoutes.accountForm,
                arguments: accounts[i],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Accounts in the first account's currency do not repeat it.
  String? get _homeCode =>
      controller.totals.isEmpty ? null : controller.totals.first.key.code;
}
