import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../profile/domain/app_language.dart';
import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/finance_rules.dart';
import '../domain/transaction.dart';
import '../domain/transaction_type.dart';
import 'finance_labels.dart';
import 'item_sheet.dart';
import 'ledger_line.dart';
import 'transaction_form_controller.dart';

/// S08: add or change an expense, an income or a transfer.
class TransactionFormPage extends GetView<TransactionFormController> {
  const TransactionFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final type = controller.type.value;
          return ListView(
            padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
            children: [
              PageHeader(
                title: _title(type),
                trailing: controller.isEditing
                    ? _DeleteButton(onTap: () => _confirmDelete(context))
                    : null,
              ),
              SizedBox(height: 14.w),
              if (controller.typeChoices.length > 1)
                SegmentedChoice<TransactionType>(
                  selected: type,
                  onChanged: controller.setType,
                  options: [
                    for (final t in controller.typeChoices) (t, _typeName(t)),
                  ],
                ),
              SizedBox(height: 16.w),
              const _AmountSection(),
              SizedBox(height: 16.w),
              if (type != TransactionType.transfer) ...[
                const _CategorySection(),
                SizedBox(height: 16.w),
              ],
              const _AccountsAndDate(),
              if (type == TransactionType.expense) ...[
                SizedBox(height: 16.w),
                const _ItemsSection(),
              ],
              SizedBox(height: 16.w),
              const _NoteField(),
              SizedBox(height: 20.w),
              if (controller.saveFailed.value)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.w),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      Strings.errSaveFailed.text,
                      style: TextStyle(fontSize: 12.sp, color: scheme.error),
                    ),
                  ),
                ),
              FilledButton(
                onPressed: controller.isSaving.value ? null : controller.save,
                child: Text(Strings.save.text),
              ),
            ],
          );
        }),
      ),
    );
  }

  String _title(TransactionType type) {
    final editing = controller.isEditing;
    return switch (type) {
      TransactionType.expense =>
        (editing ? Strings.txEditExpense : Strings.txAddExpense).text,
      TransactionType.income =>
        (editing ? Strings.txEditIncome : Strings.txAddIncome).text,
      TransactionType.transfer =>
        (editing ? Strings.txEditTransfer : Strings.txAddTransfer).text,
    };
  }

  String _typeName(TransactionType type) => switch (type) {
    TransactionType.expense => Strings.segExpense.text,
    TransactionType.income => Strings.segIncome.text,
    TransactionType.transfer => Strings.segTransfer.text,
  };

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(Strings.txDeleteTitle.text),
        content: Text(
          controller.editing!.isTransfer
              ? '${Strings.txDeleteBody.text} ${Strings.txDeleteTransferBody.text}'
              : Strings.txDeleteBody.text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(Strings.cancel.text),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(Strings.txDelete.text),
          ),
        ],
      ),
    );
    if (yes == true) await controller.delete();
  }
}

class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: Strings.txDelete.text,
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
              child: Icon(
                Icons.delete_outline,
                size: 20.w,
                color: scheme.error,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AmountSection extends GetView<TransactionFormController> {
  const _AmountSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      final currency = controller.currency;
      final error = controller.amountError.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(Strings.txFieldAmount.text),
          Semantics(
            label: Strings.txFieldAmount.text,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.w),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16.w),
                border: Border.all(
                  color: error == null
                      ? AppColors.fieldBorder(Theme.of(context).brightness)
                      : AppColors.danger,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: TextField(
                      controller: controller.amountField,
                      onChanged: controller.setAmount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      cursorColor: scheme.primary,
                      style: TextStyle(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: Strings.hintOpening.text,
                        hintStyle: TextStyle(
                          fontSize: 32.sp,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (error != null) FieldError(_amountMessage(error)),
          SizedBox(height: 10.w),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.w,
            runSpacing: 4.w,
            children: [
              for (final value in quickAmounts)
                ActionChip(
                  label: Text(
                    NumberText.digits(
                      NumberText.plainAmount(
                        value * 100,
                        2,
                        group: true,
                      ).replaceFirst(RegExp(r'\.00$'), ''),
                      language,
                    ),
                  ),
                  backgroundColor: scheme.surface,
                  side: BorderSide(color: scheme.outline),
                  onPressed: () => controller.useQuickAmount(value),
                ),
            ],
          ),
        ],
      );
    });
  }

  String _amountMessage(Object error) => error is AmountError
      ? amountErrorText(error).text
      : financeErrorMessage(error as FinanceError);
}

class _CategorySection extends GetView<TransactionFormController> {
  const _CategorySection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final contentWidth = ContentWidth.availableWidth(context);
    // Four tiles to a row on a normal phone, three when text is large.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final perRow = scale > 1.4 ? 3 : 4;
    const gap = 8.0;
    final tileWidth = (contentWidth - gap * (perRow - 1)) / perRow;
    return Obx(() {
      final categories = controller.categoriesForType;
      final selected = controller.categoryId.value;
      final error = controller.categoryError.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.txFieldCategory.text),
          if (categories.isEmpty)
            Text(
              Strings.txNoCategories.text,
              style: TextStyle(
                fontSize: 12.5.sp,
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final c in categories)
                  SizedBox(
                    width: tileWidth,
                    child: Semantics(
                      button: true,
                      selected: c.id == selected,
                      label: categoryLabel(c),
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14.w),
                        onTap: () => controller.setCategory(c.id),
                        child: Container(
                          constraints: BoxConstraints(minHeight: 76.w),
                          padding: EdgeInsets.symmetric(
                            horizontal: 4.w,
                            vertical: 8.w,
                          ),
                          decoration: BoxDecoration(
                            color: c.id == selected
                                ? Color(c.colorValue).withValues(alpha: 0.12)
                                : scheme.surface,
                            borderRadius: BorderRadius.circular(14.w),
                            border: Border.all(
                              color: c.id == selected
                                  ? Color(c.colorValue)
                                  : scheme.outline,
                              width: c.id == selected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                categoryIcon(c.iconKey),
                                size: 22.w,
                                color: Color(c.colorValue),
                              ),
                              SizedBox(height: 4.w),
                              _TileLabel(
                                text: categoryLabel(c),
                                color: scheme.onSurface,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          if (error != null) FieldError(financeErrorMessage(error)),
        ],
      );
    });
  }
}

/// The name under a category icon. A name of several words may use two
/// lines; a single long word ("Entertainment") is made smaller to fit, never
/// cut in the middle of the word.
class _TileLabel extends StatelessWidget {
  const _TileLabel({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      maxLines: text.contains(' ') ? 2 : 1,
      softWrap: text.contains(' '),
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 11.sp,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
    if (text.contains(' ')) return label;
    return FittedBox(fit: BoxFit.scaleDown, child: label);
  }
}

/// A field that shows a value and opens a picker when tapped.
class _PickerBox extends StatelessWidget {
  const _PickerBox({
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Semantics(
          button: true,
          label: label,
          value: value,
          child: InkWell(
            borderRadius: BorderRadius.circular(14.w),
            onTap: onTap,
            child: FieldBox(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: fieldTextStyle(context),
                    ),
                  ),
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
        if (error != null) FieldError(error!),
      ],
    );
  }
}

class _AccountsAndDate extends GetView<TransactionFormController> {
  const _AccountsAndDate();

  Future<void> _pickAccount(
    BuildContext context, {
    required String? selected,
    required void Function(String id) onPicked,
    required bool Function(Account) allowed,
  }) async {
    final picked = await showOptionSheet<String>(
      context,
      title: Strings.txPickAccount.text,
      selected: selected,
      options: [
        for (final a in controller.accountChoices.where(allowed))
          OptionItem(
            value: a.id,
            title: a.name,
            subtitle: '${accountTypeLabel(a.type).text} · ${a.currency.code}',
          ),
      ],
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickDate(BuildContext context) async {
    final clock = controller.clock;
    final today = clock.today();
    final current = controller.day.value;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked != null) {
      controller.setDay(CalendarDay(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final accountError = controller.accountError.value;
      final dateError = controller.dateError.value;
      final from = controller.accountById(controller.accountId.value);
      final to = controller.accountById(controller.toAccountId.value);
      final transfer = controller.isTransfer;
      final today = controller.clock.today();

      final accountBox = _PickerBox(
        label: transfer
            ? Strings.txFieldFrom.text
            : Strings.txFieldAccount.text,
        value: from?.name ?? Strings.txPickAccount.text,
        error: transfer || accountError == null
            ? null
            : financeErrorMessage(accountError),
        onTap: () => _pickAccount(
          context,
          selected: controller.accountId.value,
          onPicked: controller.setAccount,
          allowed: (_) => true,
        ),
      );
      final dateBox = _PickerBox(
        label: Strings.txFieldDate.text,
        value: DateText.field(controller.day.value, today, language),
        error: dateError == null ? null : financeErrorMessage(dateError),
        onTap: () => _pickDate(context),
      );

      if (transfer) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            accountBox,
            SizedBox(height: 14.w),
            _PickerBox(
              label: Strings.txFieldTo.text,
              value: to?.name ?? Strings.txPickAccount.text,
              error: accountError == null
                  ? null
                  : financeErrorMessage(accountError),
              onTap: () => _pickAccount(
                context,
                selected: controller.toAccountId.value,
                onPicked: controller.setToAccount,
                // Only accounts in the same currency, and not the sender.
                allowed: (a) =>
                    a.id != controller.accountId.value &&
                    a.currency == controller.currency,
              ),
            ),
            SizedBox(height: 14.w),
            dateBox,
          ],
        );
      }

      // Side by side when each half is wide enough, one above the other when
      // not (a narrow phone, or large text).
      final half = (ContentWidth.availableWidth(context) - 12) / 2;
      final scale = MediaQuery.textScalerOf(context).scale(1);
      if (half >= 150 * scale) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: accountBox),
            const SizedBox(width: 12),
            Expanded(child: dateBox),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          accountBox,
          SizedBox(height: 14.w),
          dateBox,
        ],
      );
    });
  }
}

class _ItemsSection extends GetView<TransactionFormController> {
  const _ItemsSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      final items = controller.items.toList();
      final currency = controller.currency;
      final mismatch = controller.itemsMismatch;
      final error = controller.itemsError.value;

      Future<void> edit(int? index) async {
        final result = await showItemSheet(
          context,
          currency: currency,
          existing: index == null ? null : items[index],
        );
        if (result == null) return;
        if (result.remove && index != null) {
          controller.removeItem(index);
        } else if (result.item != null) {
          index == null
              ? controller.addItem(result.item!)
              : controller.replaceItem(index, result.item!);
        }
      }

      return SoftCard(
        padding: EdgeInsets.symmetric(vertical: 6.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            Strings.itemsTitle.text,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          Strings.itemsOptional.text,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => edit(null),
                    child: Text(Strings.itemsAdd.text),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < items.length; i++) ...[
              Divider(height: 1, color: scheme.outline),
              RowTile(
                icon: Icons.shopping_basket_outlined,
                color: AppColors.amber,
                title: items[i].name,
                subtitle: _itemSubtitle(items[i], currency, language),
                trailing: items[i].amountMinor == null
                    ? null
                    : Text(
                        NumberText.money(
                          items[i].amountMinor!,
                          currency,
                          language: language,
                        ),
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                onTap: () => edit(i),
              ),
            ],
            if (mismatch != null)
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 8.w, 14.w, 6.w),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    Strings.itemsDisagree.withParams({
                      'items': NumberText.money(
                        mismatch.items,
                        currency,
                        language: language,
                      ),
                      'total': NumberText.money(
                        mismatch.total,
                        currency,
                        language: language,
                      ),
                    }),
                    style: TextStyle(fontSize: 12.sp, color: AppColors.amber),
                  ),
                ),
              ),
            if (error != null)
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 4.w, 14.w, 6.w),
                child: Text(
                  financeErrorMessage(error),
                  style: TextStyle(fontSize: 12.sp, color: AppColors.danger),
                ),
              ),
          ],
        ),
      );
    });
  }

  String? _itemSubtitle(
    TransactionItem item,
    Currency currency,
    AppLanguage language,
  ) {
    final quantity = item.quantityMilli;
    final unit = item.unit;
    if (quantity == null || unit == null) return null;
    final base =
        '${LedgerLine.quantityText(quantity, language)} '
        '${itemUnitLabel(unit).text}';
    final price = item.unitPriceMinor;
    if (price == null) return base;
    return '$base · ${NumberText.money(price, currency, language: language)} '
        '/ ${unit.baseUnit}';
  }
}

class _NoteField extends GetView<TransactionFormController> {
  const _NoteField();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final error = controller.noteError.value;
      return LabeledTextField(
        label: Strings.txFieldNote.text,
        hint: Strings.txHintNote.text,
        controller: controller.noteField,
        onChanged: controller.setNote,
        error: error == null ? null : financeErrorMessage(error),
      );
    });
  }
}
