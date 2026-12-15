import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../domain/budget.dart';
import '../domain/category.dart';
import '../domain/finance_rules.dart';
import 'budget_form_controller.dart';
import 'finance_labels.dart';

/// Add a budget, or change the limit of one (and delete it).
class BudgetFormPage extends GetView<BudgetFormController> {
  const BudgetFormPage({super.key});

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
                  ? Strings.budgetFormEdit.text
                  : Strings.budgetFormAdd.text,
            ),
            SizedBox(height: 16.w),
            Obx(() {
              // Read first, always: GetX needs every Obx to read something
              // observable, even when it ends up showing nothing.
              final period = controller.period.value;
              if (controller.isEditing) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FieldLabel(Strings.fieldBudgetPeriod.text),
                  SegmentedChoice<BudgetPeriod>(
                    selected: period,
                    onChanged: controller.setPeriod,
                    options: [
                      (BudgetPeriod.monthly, Strings.segMonthly.text),
                      (BudgetPeriod.weekly, Strings.segWeekly.text),
                    ],
                  ),
                  SizedBox(height: 14.w),
                ],
              );
            }),
            const _TargetField(),
            SizedBox(height: 14.w),
            const _AmountField(),
            if (controller.isEditing)
              Padding(
                padding: EdgeInsets.only(top: 10.w),
                child: Text(
                  Strings.budgetFixedNote.text,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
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
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () => _confirmDelete(context),
                child: Text(Strings.budgetDelete.text),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(Strings.budgetDeleteTitle.text),
        content: Text(Strings.budgetDeleteBody.text),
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

class _TargetField extends GetView<BudgetFormController> {
  const _TargetField();

  String _name(Category? c) =>
      c == null ? Strings.budgetAllSpending.text : categoryLabel(c);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final error = controller.targetError.value;
      final choices = controller.targetChoices;
      final selected = choices.where(
        (c) => c?.id == controller.categoryId.value,
      );
      final label = selected.isEmpty
          ? Strings.budgetPickFor.text
          : _name(selected.first);
      final editable = !controller.isEditing && choices.length > 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.fieldBudgetFor.text),
          Semantics(
            button: editable,
            label: Strings.fieldBudgetFor.text,
            value: label,
            child: InkWell(
              borderRadius: BorderRadius.circular(14.w),
              onTap: editable
                  ? () async {
                      final picked = await showOptionSheet<String>(
                        context,
                        title: Strings.budgetPickFor.text,
                        selected: controller.categoryId.value ?? '',
                        options: [
                          for (final c in choices)
                            OptionItem(value: c?.id ?? '', title: _name(c)),
                        ],
                      );
                      if (picked != null) {
                        controller.setTarget(picked.isEmpty ? null : picked);
                      }
                    }
                  : null,
              child: FieldBox(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label, style: fieldTextStyle(context)),
                    ),
                    if (editable)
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
          if (error != null) FieldError(financeErrorMessage(error)),
        ],
      );
    });
  }
}

class _AmountField extends GetView<BudgetFormController> {
  const _AmountField();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final error = controller.amountError.value;
      return LabeledTextField(
        label: controller.isForeign
            ? '${Strings.fieldBudgetLimit.text} (${controller.currency.code})'
            : Strings.fieldBudgetLimit.text,
        hint: Strings.hintOpening.text,
        controller: controller.amountField,
        onChanged: controller.setAmount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        error: error == null
            ? null
            : (error is AmountError
                  ? amountErrorText(error).text
                  : financeErrorMessage(error as FinanceError)),
      );
    });
  }
}
