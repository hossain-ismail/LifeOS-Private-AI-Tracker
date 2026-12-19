import '../edition.dart';
import '../../features/backup/domain/backup_service.dart';
import '../../features/documents/domain/document_use_cases.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/layout/scale.dart';
import '../../features/finance/presentation/user_context.dart';
import '../../features/profile/domain/app_language.dart';
import '../../features/profile/domain/currency.dart';
import '../../features/settings/domain/change_currency.dart';
import '../../shared/format/number_text.dart';
import '../../features/profile/domain/profile_use_cases.dart';
import '../../shared/format/current_language.dart';
import '../translations/app_translations.dart';
import '../../features/settings/domain/theme_choice.dart';
import '../../features/settings/domain/week_start.dart';
import '../../features/settings/theme_setting.dart';
import '../../shared/widgets/option_sheet.dart';
import '../../shared/widgets/content_width.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/soft_card.dart';
import '../../features/ai/models/domain/model_catalog.dart';
import '../../features/app_lock/presentation/app_lock_controller.dart';
import '../../features/app_lock/presentation/pin_setup_page.dart';
import '../../shared/widgets/app_toggle.dart';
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
            SectionLabel(Strings.settingsSecMoney.text),
            SoftCard(
              child: Column(
                children: [
                  if (Get.isRegistered<ChangeCurrency>()) ...[
                    const _CurrencyRow(),
                    Divider(height: 1, color: scheme.outline),
                  ],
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
                  Divider(height: 1, color: scheme.outline),
                  RowTile(
                    icon: Icons.pie_chart_outline,
                    color: AppColors.money,
                    title: Strings.settingsBudgets.text,
                    subtitle: Strings.settingsBudgetsDesc.text,
                    trailing: _chevron(scheme),
                    onTap: () => Get.toNamed<void>(AppRoutes.budgets),
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.w),
            SectionLabel(Strings.settingsSecLife.text),
            SoftCard(
              child: Column(
                children: [
                  RowTile(
                    icon: Icons.flag_outlined,
                    color: AppColors.indigo,
                    title: Strings.settingsGoals.text,
                    subtitle: Strings.settingsGoalsDesc.text,
                    trailing: _chevron(scheme),
                    onTap: () => Get.toNamed<void>(AppRoutes.goals),
                  ),
                  if (Get.isRegistered<WatchDocuments>()) ...[
                    Divider(height: 1, color: scheme.outline),
                    RowTile(
                      icon: Icons.description_outlined,
                      color: AppColors.indigo,
                      title: Strings.settingsDocuments.text,
                      subtitle:
                          (Edition.medical
                                  ? Strings.settingsDocumentsDesc
                                  : Strings.settingsDocumentsDescPlay)
                              .text,
                      trailing: _chevron(scheme),
                      onTap: () => Get.toNamed<void>(AppRoutes.documents),
                    ),
                  ],
                ],
              ),
            ),
            if (Get.isRegistered<ModelCatalog>()) ...[
              SizedBox(height: 14.w),
              SectionLabel(Strings.settingsSecAssistant.text),
              SoftCard(
                child: Column(
                  children: [
                    RowTile(
                      icon: Icons.auto_awesome_outlined,
                      color: AppColors.indigo,
                      title: Strings.settingsAiModel.text,
                      subtitle: Strings.settingsAiModelDesc.text,
                      trailing: _chevron(scheme),
                      onTap: () => Get.toNamed<void>(AppRoutes.aiModels),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 14.w),
            SectionLabel(Strings.settingsSecApp.text),
            SoftCard(
              child: Column(
                children: [
                  if (Get.isRegistered<AppLockController>()) ...[
                    const _AppLockRows(),
                    Divider(height: 1, color: scheme.outline),
                  ],
                  const _WeekStartRow(),
                  if (Get.isRegistered<BackupService>()) ...[
                    Divider(height: 1, color: scheme.outline),
                    RowTile(
                      icon: Icons.save_alt,
                      color: AppColors.primary,
                      title: Strings.backupTitle.text,
                      subtitle: Strings.backupSubtitle.text,
                      trailing: _chevron(scheme),
                      onTap: () => Get.toNamed<void>(AppRoutes.backup),
                    ),
                  ],
                  if (Get.isRegistered<ThemeSetting>()) ...[
                    Divider(height: 1, color: scheme.outline),
                    const _ThemeRow(),
                  ],
                  if (Get.isRegistered<SaveUserProfile>()) ...[
                    Divider(height: 1, color: scheme.outline),
                    const _LanguageRow(),
                  ],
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

/// "First day of the week": shows the chosen day and lets the user change it.
class _WeekStartRow extends StatelessWidget {
  const _WeekStartRow();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final context0 = Get.find<UserContext>();
    return Obx(() {
      final day = context0.weekStart.value;
      return RowTile(
        icon: Icons.calendar_today_outlined,
        color: AppColors.primary,
        title: Strings.settingsWeekStart.text,
        subtitle: Strings.settingsWeekStartDesc.text,
        trailing: Text(
          Strings.weekdays[day - 1].text,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        onTap: () async {
          final picked = await showOptionSheet<int>(
            context,
            title: Strings.pickWeekStart.text,
            selected: day,
            options: [
              for (final d in WeekStart.choices)
                OptionItem(value: d, title: Strings.weekdays[d - 1].text),
            ],
          );
          if (picked != null) await Get.find<SetWeekStart>()(picked);
        },
      );
    });
  }
}

/// "Language": Bangla or English for the app's own words. What the user typed
/// stays as typed.
class _LanguageRow extends StatelessWidget {
  const _LanguageRow();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = Get.find<UserContext>();
    return Obx(() {
      final profile = user.saved.value;
      final shown = currentLanguage();
      return RowTile(
        icon: Icons.translate,
        color: AppColors.indigo,
        title: Strings.settingsLanguage.text,
        subtitle: Strings.settingsLanguageDesc.text,
        trailing: _value(scheme, shown.nativeName),
        onTap: () async {
          if (profile == null) return;
          final picked = await showOptionSheet<AppLanguage>(
            context,
            title: Strings.settingsLanguage.text,
            selected: shown,
            options: [
              for (final l in AppLanguage.values)
                OptionItem(value: l, title: l.nativeName),
            ],
          );
          if (picked == null) return;
          await Get.find<SaveUserProfile>()(profile.copyWith(language: picked));
          await AppTranslations.apply(picked);
        },
      );
    });
  }
}

/// "Currency": the symbol and currency of the user's money. Asks before
/// changing, because nothing is converted.
class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow();

  Future<void> _pick(BuildContext context, Currency now) async {
    final picked = await showOptionSheet<Currency>(
      context,
      title: Strings.pickCurrency.text,
      selected: now,
      options: [
        for (final c in Currencies.all)
          OptionItem(
            value: c,
            title: '${Strings.currencyName(c).text} (${c.label})',
          ),
      ],
    );
    if (picked == null || picked == now || !context.mounted) return;
    final language = currentLanguage();
    String sample(Currency c) =>
        NumberText.money(500 * _units(c), c, language: language);
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(
          Strings.currencyChangeTitle.withParams({'code': picked.code}),
        ),
        content: Text(
          [
            Strings.currencyChangeBody.withParams({
              'from': sample(now),
              'to': sample(picked),
            }),
            if (picked.minorUnitDigits < now.minorUnitDigits)
              Strings.currencyChangeRounds.text,
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(Strings.cancel.text),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(Strings.currencyChangeConfirm.text),
          ),
        ],
      ),
    );
    if (sure == true) await Get.find<ChangeCurrency>()(picked);
  }

  static int _units(Currency c) => c.minorUnitDigits == 0 ? 1 : 100;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = Get.find<UserContext>();
    return Obx(() {
      final currency = user.currency.value;
      return RowTile(
        icon: Icons.currency_exchange,
        color: AppColors.money,
        title: Strings.settingsCurrency.text,
        subtitle: Strings.settingsCurrencyDesc.text,
        trailing: _value(scheme, currency.label),
        onTap: () => _pick(context, currency),
      );
    });
  }
}

/// "Appearance": light, dark, or the same as the phone.
class _ThemeRow extends StatelessWidget {
  const _ThemeRow();

  static String _name(ThemeChoice c) => switch (c) {
    ThemeChoice.system => Strings.themeSystem.text,
    ThemeChoice.light => Strings.themeLight.text,
    ThemeChoice.dark => Strings.themeDark.text,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Get.find<ThemeSetting>();
    return Obx(() {
      final chosen = theme.choice.value;
      return RowTile(
        icon: Icons.dark_mode_outlined,
        color: AppColors.indigo,
        title: Strings.settingsTheme.text,
        subtitle: Strings.settingsThemeDesc.text,
        trailing: _value(scheme, _name(chosen)),
        onTap: () async {
          final picked = await showOptionSheet<ThemeChoice>(
            context,
            title: Strings.settingsTheme.text,
            selected: chosen,
            options: [
              for (final c in ThemeChoice.values)
                OptionItem(value: c, title: _name(c)),
            ],
          );
          if (picked != null) await theme.choose(picked);
        },
      );
    });
  }
}

/// The chosen value at the end of a settings row.
Widget _value(ColorScheme scheme, String text) => Text(
  text,
  style: TextStyle(
    fontSize: 13.sp,
    fontWeight: FontWeight.w700,
    color: scheme.onSurface,
  ),
);

/// "App lock": a switch, and "Change PIN" when it is on. Turning it on or off
/// goes through the PIN screens, never straight from the switch.
class _AppLockRows extends StatelessWidget {
  const _AppLockRows();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lock = Get.find<AppLockController>();
    return Obx(() {
      final on = lock.enabled.value;
      void open(PinSetupMode mode) =>
          Get.toNamed<void>(AppRoutes.pinSetup, arguments: {'mode': mode.name});
      return Column(
        children: [
          RowTile(
            icon: Icons.lock_outline,
            color: AppColors.primary,
            title: Strings.settingsAppLock.text,
            subtitle: Strings.settingsAppLockDesc.text,
            trailing: AppToggle(value: on),
            onTap: () => open(on ? PinSetupMode.disable : PinSetupMode.enable),
          ),
          if (on) ...[
            Divider(height: 1, color: scheme.outline),
            RowTile(
              icon: Icons.password,
              color: AppColors.indigo,
              title: Strings.settingsChangePin.text,
              subtitle: Strings.settingsChangePinDesc.text,
              trailing: Icon(
                Icons.chevron_right,
                size: 20.w,
                color: scheme.onSurfaceVariant,
              ),
              onTap: () => open(PinSetupMode.change),
            ),
          ],
        ],
      );
    });
  }
}
