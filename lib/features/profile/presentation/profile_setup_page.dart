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
                    const SizedBox(height: 13),
                    const _Avatar(),
                    const SizedBox(height: 13),
                    const _NameField(),
                    const SizedBox(height: 13),
                    const _CurrencyAndLanguage(),
                    const SizedBox(height: 13),
                    const _TimezoneField(),
                    const SizedBox(height: 13),
                    const _SectionLabel(),
                    const SizedBox(height: 13),
                    const _ModulesCard(),
                    const _KeepOneModuleHint(),
                    const Spacer(),
                    const SizedBox(height: 16),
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
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_CurrencyField(), SizedBox(height: 13), _LanguageField()],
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
            radius: 24,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outline),
                  ),
                  child: Icon(
                    Icons.chevron_left,
                    size: 22,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  Strings.profileTitle.text,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: _spacing(-0.4),
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                Strings.profileSubtitle.text,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(width: 48),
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
          width: 66,
          height: 66,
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
                ? const Icon(Icons.person, size: 32, color: Colors.white)
                : Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 27,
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
      constraints: const BoxConstraints(minHeight: 48),
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 15),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: AppColors.fieldBorder(theme.brightness)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

TextStyle _fieldText(BuildContext context) => TextStyle(
  fontSize: 13.5,
  fontWeight: FontWeight.w600,
  color: Theme.of(context).colorScheme.onSurface,
);

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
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
                  padding: const EdgeInsets.only(top: 6),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      Strings.profileNameTooLong.withParams({
                        'max': '${UserProfile.maxNameLength}',
                      }),
                      style: const TextStyle(
                        fontSize: 12,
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
            borderRadius: BorderRadius.circular(14),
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
                    fontSize: 13.5,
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
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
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
          fontSize: 11,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          for (var i = 0; i < AppModule.values.length; i++) ...[
            _ModuleRow(module: AppModule.values[i]),
            if (i < AppModule.values.length - 1)
              Divider(height: 1, thickness: 1, color: scheme.outline),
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
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(style.icon, size: 20, color: style.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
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
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  Strings.profileKeepOneModule.text,
                  style: const TextStyle(fontSize: 12, color: AppColors.danger),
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
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  Strings.profileSaveError.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.danger),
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
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: TextStyle(
            fontSize: 15,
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
