import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../domain/meal.dart';
import 'health_form_page.dart';
import 'health_labels.dart';
import 'meal_form_controller.dart';
import 'meal_labels.dart';

/// Add or change a meal: which meal, how much, what was in it, when.
class MealFormPage extends GetView<MealFormController> {
  const MealFormPage({super.key});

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
                  ? Strings.foodFormEdit.text
                  : Strings.foodFormAdd.text,
            ),
            SizedBox(height: 16.w),
            const _TypeChoice(),
            SizedBox(height: 14.w),
            const _AmountChoice(),
            SizedBox(height: 14.w),
            const _Items(),
            SizedBox(height: 14.w),
            const _When(),
            SizedBox(height: 14.w),
            Obx(
              () => LabeledTextField(
                label: Strings.txFieldNote.text,
                hint: Strings.txHintNote.text,
                controller: controller.noteField,
                onChanged: (_) => controller.clearError('note'),
                textCapitalization: TextCapitalization.sentences,
                error: controller.errors['note'],
              ),
            ),
            SizedBox(height: 20.w),
            Obx(() {
              final m = controller.errors['general'];
              return m == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: EdgeInsets.only(bottom: 10.w),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          m,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: scheme.error,
                          ),
                        ),
                      ),
                    );
            }),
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
                child: Text(Strings.foodDelete.text),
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
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(Strings.foodDeleteTitle.text),
        content: Text(Strings.foodDeleteBody.text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(Strings.cancel.text),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(Strings.txDelete.text),
          ),
        ],
      ),
    );
    if (yes == true) await controller.delete();
  }
}

class _TypeChoice extends GetView<MealFormController> {
  const _TypeChoice();

  @override
  Widget build(BuildContext context) => Obx(
    () => ChoiceRow<MealType>(
      label: Strings.foodFieldType.text,
      selected: controller.type.value,
      onChanged: (v) => controller.type.value = v,
      options: [for (final t in MealType.values) (t, mealTypeLabel(t).text)],
    ),
  );
}

class _AmountChoice extends GetView<MealFormController> {
  const _AmountChoice();

  @override
  Widget build(BuildContext context) => Obx(
    () => ChoiceRow<MealAmount>(
      label: Strings.foodFieldAmount.text,
      selected: controller.amount.value,
      onChanged: (v) => controller.amount.value = v,
      options: [
        for (final a in MealAmount.values) (a, mealAmountLabel(a).text),
      ],
    ),
  );
}

/// The foods in the meal, a search box, and what can be added.
class _Items extends GetView<MealFormController> {
  const _Items();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      final items = controller.items.toList();
      final matches = controller.matches;
      final typed = controller.typedName;
      final own = controller.ownMatches;
      final error = controller.errors['items'];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(Strings.foodFieldItems.text),
          if (items.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 8.w),
              child: Wrap(
                spacing: 8.w,
                runSpacing: 6.w,
                children: [
                  for (final item in items)
                    InputChip(
                      label: Text(itemName(item, language)),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                      backgroundColor: scheme.surface,
                      side: BorderSide(color: scheme.outline),
                      deleteButtonTooltipMessage: Strings.foodRemoveItem
                          .withParams({'name': itemName(item, language)}),
                      onDeleted: () => controller.removeItem(item),
                    ),
                ],
              ),
            ),
          Semantics(
            label: Strings.foodFieldItems.text,
            child: FieldBox(
              child: TextField(
                controller: controller.searchField,
                onChanged: controller.setQuery,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                style: fieldTextStyle(context),
                cursorColor: scheme.primary,
                decoration: InputDecoration.collapsed(
                  hintText: Strings.foodHintSearch.text,
                  hintStyle: fieldTextStyle(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
          if (error != null) FieldError(error),
          if (matches.isNotEmpty || typed != null || own.isNotEmpty) ...[
            SizedBox(height: 8.w),
            Wrap(
              spacing: 8.w,
              runSpacing: 4.w,
              children: [
                for (final f in matches)
                  ActionChip(
                    label: Text(language.code == 'bn' ? f.bn : f.en),
                    backgroundColor: scheme.surface,
                    side: BorderSide(color: scheme.outline),
                    onPressed: () => controller.addBuiltIn(f),
                  ),
                for (final n in own)
                  ActionChip(
                    avatar: Icon(Icons.history, size: 16.w),
                    label: Text(n),
                    backgroundColor: scheme.surface,
                    side: BorderSide(color: scheme.outline),
                    onPressed: () => controller.addTyped(n),
                  ),
                if (typed != null)
                  ActionChip(
                    avatar: Icon(Icons.add, size: 16.w),
                    label: Text(
                      Strings.foodAddTyped.withParams({'name': typed}),
                    ),
                    backgroundColor: scheme.surface,
                    side: BorderSide(color: scheme.primary),
                    onPressed: () => controller.addTyped(typed),
                  ),
              ],
            ),
          ],
        ],
      );
    });
  }
}

class _When extends GetView<MealFormController> {
  const _When();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final today = controller.clock.today();
      final dayBox = PickerBox(
        label: Strings.txFieldDate.text,
        value: DateText.field(controller.day.value, today, language),
        onTap: () async {
          final d = await pickDayFor(
            context,
            today: today,
            current: controller.day.value,
          );
          if (d != null) {
            controller.day.value = d;
            controller.clearError('time');
          }
        },
      );
      final timeBox = PickerBox(
        label: Strings.healthFieldTime.text,
        value: clockText(controller.timeMinutes.value, language),
        error: controller.errors['time'],
        onTap: () async {
          final m = await pickClockTime(context, controller.timeMinutes.value);
          if (m != null) {
            controller.timeMinutes.value = m;
            controller.clearError('time');
          }
        },
      );
      return sideBySide(context, dayBox, timeBox);
    });
  }
}
