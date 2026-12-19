import '../../../app/edition.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/widgets/app_toggle.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../domain/app_language.dart';
import '../domain/app_module.dart';
import '../domain/currency.dart';
import '../domain/timezone_service.dart';
import '../domain/user_profile.dart';
import 'profile_setup_controller.dart';
import '../../../core/layout/scale.dart';

/// S02. The user's name, currency, language, time zone and modules.
class ProfileSetupPage extends GetView<ProfileSetupController> {
  const ProfileSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  ContentWidth.sidePadding(context),
                  16,
                  ContentWidth.sidePadding(context),
                  18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Header(),
                    SizedBox(height: 13.w),
                    const _Avatar(),
                    SizedBox(height: 13.w),
                    const _NameField(),
                    SizedBox(height: 13.w),
                    const _CurrencyAndLanguage(),
                    SizedBox(height: 13.w),
                    const _TimezoneField(),
                    SizedBox(height: 13.w),
                    const _SectionLabel(),
                    SizedBox(height: 13.w),
                    const _ModulesCard(),
                    const _KeepOneModuleHint(),
                    const Spacer(),
                    SizedBox(height: 16.w),
                    const _SaveError(),
                    const _ContinueButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Currency and Language side by side, as in the design, when each half is
/// wide enough for its content. On a narrow phone or with large text they are
/// stacked instead of overflowing.
class _CurrencyAndLanguage extends StatelessWidget {
  const _CurrencyAndLanguage();

  /// Room the Language field needs at normal text size, in logical pixels.
  static const double _neededHalf = 150;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    // Not a LayoutBuilder: the page lays out its children by intrinsic height,
    // which LayoutBuilder cannot answer. The page keeps its content in a
    // centred column of limited width, so use that width.
    final contentWidth = ContentWidth.availableWidth(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final half = (contentWidth - _gap) / 2;

    if (half >= _neededHalf * textScale) {
      return const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _CurrencyField()),
          SizedBox(width: _gap),
          Expanded(child: _LanguageField()),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CurrencyField(),
        SizedBox(height: 13.w),
        _LanguageField(),
      ],
    );
  }
}

/// Letter-spacing makes Bengali letters fall apart (they join into shapes),
/// so tight/wide spacing is used for English only.
bool _isBengali() => Get.locale?.languageCode == AppLanguage.bengali.code;

double _spacing(double emSize) => _isBengali() ? 0 : emSize;

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        // 36 px circle as in the design, inside a 48 px tap area.
        Semantics(
          button: true,
          label: MaterialLocalizations.of(context).backButtonTooltip,
          excludeSemantics: true,
          child: InkResponse(
            onTap: Get.back,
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
                  child: Icon(
                    Icons.chevron_left,
                    size: 22.w,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 4.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  Strings.profileTitle.text,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                    height: 1.2.w,
                    letterSpacing: _spacing(-0.4),
                    color: scheme.onSurface,
                  ),
                ),
              ),
              SizedBox(height: 1.w),
              Text(
                Strings.profileSubtitle.text,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: tapSize()),
      ],
    );
  }
}

class _Avatar extends GetView<ProfileSetupController> {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ExcludeSemantics(
        child: Container(
          width: 66.w,
          height: 66.w,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.violet],
            ),
          ),
          child: Obx(() {
            final initial = controller.avatarInitial;
            return initial == null
                ? Icon(Icons.person, size: 32.w, color: Colors.white)
                : Text(
                    initial,
                    style: TextStyle(
                      fontSize: 27.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  );
          }),
        ),
      ),
    );
  }
}

/// The white rounded box the design puts around every field.
class _FieldBox extends StatelessWidget {
  const _FieldBox({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: BoxConstraints(minHeight: tapSize()),
      padding: padding ?? EdgeInsets.symmetric(horizontal: 15.w),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: AppColors.fieldBorder(theme.brightness)),
        borderRadius: BorderRadius.circular(14.w),
      ),
      child: child,
    );
  }
}

TextStyle _fieldText(BuildContext context) => TextStyle(
  fontSize: 13.5.sp,
  fontWeight: FontWeight.w600,
  color: Theme.of(context).colorScheme.onSurface,
);

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.w),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _NameField extends GetView<ProfileSetupController> {
  const _NameField();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(Strings.profileName.text),
        Semantics(
          label: Strings.profileName.text,
          child: _FieldBox(
            child: TextField(
              onChanged: controller.setName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              style: _fieldText(context),
              cursorColor: scheme.primary,
              decoration: InputDecoration.collapsed(
                hintText: Strings.profileNameHint.text,
                hintStyle: _fieldText(context)
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
        Obx(
          () => controller.nameTooLong
              ? Padding(
                  padding: EdgeInsets.only(top: 6.w),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      Strings.profileNameTooLong.withParams({
                        'max': '${UserProfile.maxNameLength}',
                      }),
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// A field that shows a value and opens a picker when tapped.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        Semantics(
          button: true,
          label: '$label: $value',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(14.w),
            onTap: onTap,
            child: _FieldBox(child: Text(value, style: _fieldText(context))),
          ),
        ),
      ],
    );
  }
}

class _CurrencyField extends GetView<ProfileSetupController> {
  const _CurrencyField();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.currency.value;
      return _PickerField(
        label: Strings.profileCurrency.text,
        value: c.label,
        onTap: () async {
          final picked = await showOptionSheet<Currency>(
            context,
            title: Strings.pickCurrency.text,
            selected: c,
            searchable: true,
            options: [
              for (final currency in Currencies.all)
                OptionItem(
                  value: currency,
                  title: currency.label,
                  subtitle: Strings.currencyName(currency).text,
                  // Find a currency by its name in either language.
                  searchText:
                      '${Strings.currencyName(currency).en} '
                      '${Strings.currencyName(currency).bn}',
                ),
            ],
          );
          if (picked != null) controller.setCurrency(picked);
        },
      );
    });
  }
}

class _LanguageField extends GetView<ProfileSetupController> {
  const _LanguageField();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(Strings.profileLanguage.text),
        _FieldBox(
          padding: EdgeInsets.zero,
          child: Obx(
            () => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LanguageSegment(
                  label: AppLanguage.bengali.nativeName,
                  description: AppLanguage.bengali.nativeName,
                  selected: controller.language.value == AppLanguage.bengali,
                  onTap: () => controller.setLanguage(AppLanguage.bengali),
                ),
                Text(
                  '/',
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                _LanguageSegment(
                  label: 'EN',
                  description: AppLanguage.english.nativeName,
                  selected: controller.language.value == AppLanguage.english,
                  onTap: () => controller.setLanguage(AppLanguage.english),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LanguageSegment extends StatelessWidget {
  const _LanguageSegment({
    required this.label,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// What a screen reader says (the language's full name).
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: description,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14.w),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.w),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimezoneField extends GetView<ProfileSetupController> {
  const _TimezoneField();

  String _offsetLabel(String id) => formatGmtOffset(
    controller.timezones.offsetAt(id, DateTime.now().toUtc()),
  );

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final id = controller.timezoneId.value;
      return _PickerField(
        label: Strings.profileTimezone.text,
        value: '$id · ${_offsetLabel(id)}',
        onTap: () async {
          final picked = await showOptionSheet<String>(
            context,
            title: Strings.pickTimezone.text,
            selected: id,
            searchable: true,
            options: [
              for (final zone in controller.timezones.ids)
                OptionItem(
                  value: zone,
                  title: zone.replaceAll('_', ' '),
                  subtitle: _offsetLabel(zone),
                ),
            ],
          );
          if (picked != null) controller.setTimezone(picked);
        },
      );
    });
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel();

  @override
  Widget build(BuildContext context) {
    final text = Strings.profileModules.text;
    return Semantics(
      header: true,
      child: Text(
        // Capital letters and wide spacing only make sense in English.
        _isBengali() ? text : text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: _spacing(0.99),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Icon and colour of each module, from the logo.
({IconData icon, Color color}) _moduleStyle(AppModule module) =>
    switch (module) {
      AppModule.money => (
        icon: Icons.account_balance_wallet_outlined,
        color: AppColors.money,
      ),
      AppModule.time => (icon: Icons.schedule_outlined, color: AppColors.time),
      AppModule.health => (
        icon: Icons.favorite_border,
        color: AppColors.health,
      ),
      AppModule.medicines => (
        icon: Icons.medication_outlined,
        color: AppColors.health,
      ),
    };

class _ModulesCard extends GetView<ProfileSetupController> {
  const _ModulesCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The Google Play edition has no medicines module.
    final offered = [
      for (final m in AppModule.values)
        if (Edition.medical || m != AppModule.medicines) m,
    ];
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.w),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(20.w),
      ),
      child: Column(
        children: [
          for (var i = 0; i < offered.length; i++) ...[
            _ModuleRow(module: offered[i]),
            if (i < offered.length - 1)
              Divider(height: 1.w, thickness: 1.w, color: scheme.outline),
          ],
        ],
      ),
    );
  }
}

class _ModuleRow extends GetView<ProfileSetupController> {
  const _ModuleRow({required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = _moduleStyle(module);
    final name = Strings.moduleName(module).text;
    final description = Strings.moduleDescription(module).text;

    return Obx(() {
      final on = controller.modules.contains(module);
      return Semantics(
        toggled: on,
        label: '$name, $description',
        onTap: () => controller.toggleModule(module),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => controller.toggleModule(module),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12.w),
            child: Row(
              children: [
                Container(
                  width: 39.w,
                  height: 39.w,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(13.w),
                  ),
                  child: Icon(style.icon, size: 20.w, color: style.color),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12.w),
                AppToggle(value: on),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _KeepOneModuleHint extends GetView<ProfileSetupController> {
  const _KeepOneModuleHint();

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => controller.keepOneModuleHint.value
          ? Padding(
              padding: EdgeInsets.only(top: 8.w),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  Strings.profileKeepOneModule.text,
                  style: TextStyle(fontSize: 12.sp, color: AppColors.danger),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _SaveError extends GetView<ProfileSetupController> {
  const _SaveError();

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => controller.saveFailed.value
          ? Padding(
              padding: EdgeInsets.only(bottom: 10.w),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  Strings.profileSaveError.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.sp, color: AppColors.danger),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _ContinueButton extends GetView<ProfileSetupController> {
  const _ContinueButton();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saving = controller.isSaving.value;
      return FilledButton(
        onPressed: controller.canContinue ? controller.save : null,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.w),
          ),
          textStyle: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: _spacing(-0.15),
          ),
        ),
        child: Text(
          saving ? Strings.profileSaving.text : Strings.profileContinue.text,
        ),
      );
    });
  }
}
