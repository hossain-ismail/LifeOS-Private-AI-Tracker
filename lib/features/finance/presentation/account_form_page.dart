import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/currency.dart';
import '../domain/finance_rules.dart';
import 'account_form_controller.dart';
import 'finance_labels.dart';

/// Add a new account, or change one (name, type, opening balance, archive).
class AccountFormPage extends GetView<AccountFormController> {
  const AccountFormPage({super.key});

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
              title: controller.isEditing
                  ? Strings.accountFormEdit.text
                  : Strings.accountFormAdd.text,
              subtitle: Strings.accountFormSubtitle.text,
            ),
            SizedBox(height: 16.w),
            FieldLabel(Strings.fieldAccountType.text),
            const _TypeTiles(),
            SizedBox(height: 14.w),
            const _NameField(),
            const _Suggestions(),
            SizedBox(height: 14.w),
            const _OpeningField(),
            SizedBox(height: 14.w),
            const _CurrencyField(),
            SizedBox(height: 20.w),
            Obx(
              () => controller.saveFailed.value
                  ? Padding(
                      padding: EdgeInsets.only(bottom: 10.w),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          Strings.errSaveFailed.text,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: scheme.error,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Obx(
              () => FilledButton(
                onPressed: controller.isSaving.value ? null : controller.save,
                child: Text(Strings.save.text),
              ),
            ),
            if (controller.isEditing) ...[
              SizedBox(height: 10.w),
              const _ArchiveButton(),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypeTiles extends GetView<AccountFormController> {
  const _TypeTiles();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(
      () => Wrap(
        spacing: 8.w,
        runSpacing: 8.w,
        children: [
          for (final type in accountTypeOrder)
            Semantics(
              button: true,
              selected: controller.type.value == type,
              label: accountTypeLabel(type).text,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(14.w),
                onTap: () => controller.setType(type),
                child: Container(
                  constraints: BoxConstraints(minWidth: 72.w, minHeight: 64.w),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.w,
                  ),
                  decoration: BoxDecoration(
                    color: controller.type.value == type
                        ? accountTypeColor(type).withValues(alpha: 0.12)
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(14.w),
                    border: Border.all(
                      color: controller.type.value == type
                          ? accountTypeColor(type)
                          : scheme.outline,
                      width: controller.type.value == type ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        accountTypeIcon(type),
                        size: 22.w,
                        color: accountTypeColor(type),
                      ),
                      SizedBox(height: 4.w),
                      Text(
                        accountTypeLabel(type).text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NameField extends GetView<AccountFormController> {
  const _NameField();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final error = controller.nameError.value;
      return LabeledTextField(
        label: Strings.fieldAccountName.text,
        hint: Strings.hintAccountName.text,
        controller: controller.nameField,
        onChanged: controller.setName,
        textCapitalization: TextCapitalization.words,
        error: error == null ? null : financeErrorMessage(error),
      );
    });
  }
}

class _Suggestions extends GetView<AccountFormController> {
  const _Suggestions();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final names = controller.suggestions;
      if (names.isEmpty) return const SizedBox.shrink();
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: EdgeInsets.only(top: 8.w),
        child: Wrap(
          spacing: 8.w,
          runSpacing: 8.w,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              Strings.suggestedNames.text,
              style: TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant),
            ),
            for (final name in names)
              ActionChip(
                label: Text(name),
                backgroundColor: scheme.surface,
                side: BorderSide(color: scheme.outline),
                onPressed: () => controller.useSuggestion(name),
              ),
          ],
        ),
      );
    });
  }
}

class _OpeningField extends GetView<AccountFormController> {
  const _OpeningField();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final error = controller.amountError.value;
      return LabeledTextField(
        label: Strings.fieldOpening.text,
        hint: Strings.hintOpening.text,
        controller: controller.openingField,
        onChanged: controller.setOpening,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        error: error == null ? null : _amountMessage(error),
      );
    });
  }

  String _amountMessage(Object error) => error is FinanceError
      ? financeErrorMessage(error)
      : amountErrorText(error as AmountError).text;
}

class _CurrencyField extends GetView<AccountFormController> {
  const _CurrencyField();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final currency = controller.currency.value;
      final editing = controller.isEditing;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.fieldCurrency.text),
          Semantics(
            button: !editing,
            label: Strings.fieldCurrency.text,
            child: InkWell(
              borderRadius: BorderRadius.circular(14.w),
              onTap: editing
                  ? null
                  : () async {
                      final picked = await showOptionSheet<Currency>(
                        context,
                        title: Strings.pickCurrency.text,
                        selected: currency,
                        searchable: true,
                        options: [
                          for (final c in Currencies.all)
                            OptionItem(
                              value: c,
                              title: c.label,
                              subtitle: Strings.currencyName(c).text,
                            ),
                        ],
                      );
                      if (picked != null) controller.setCurrency(picked);
                    },
              child: FieldBox(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${currency.label} · ${Strings.currencyName(currency).text}',
                        style: fieldTextStyle(context),
                      ),
                    ),
                    if (!editing)
                      Icon(
                        Icons.expand_more,
                        size: 20.w,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (editing)
            Padding(
              padding: EdgeInsets.only(top: 6.w),
              child: Text(
                Strings.currencyLocked.text,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _ArchiveButton extends GetView<AccountFormController> {
  const _ArchiveButton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final archived = controller.archived.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton(
            onPressed: controller.isSaving.value
                ? null
                : controller.toggleArchived,
            child: Text(
              archived
                  ? Strings.unarchiveAccount.text
                  : Strings.archiveAccount.text,
            ),
          ),
          if (!archived)
            Padding(
              padding: EdgeInsets.only(top: 6.w),
              child: Text(
                Strings.archiveAccountNote.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
    });
  }
}
