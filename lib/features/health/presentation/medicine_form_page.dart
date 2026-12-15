import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/widgets/choice_style.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/time/user_clock.dart';
import '../domain/medicine.dart';
import 'health_form_page.dart';
import 'health_labels.dart';
import 'medicine_form_controller.dart';
import 'medicine_labels.dart';

/// S18: add a medicine, or change or stop one.
class MedicineFormPage extends GetView<MedicineFormController> {
  const MedicineFormPage({super.key});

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
                  ? Strings.medFormEdit.text
                  : Strings.medFormAdd.text,
            ),
            SizedBox(height: 16.w),
            Obx(
              () => LabeledTextField(
                label: Strings.medFieldName.text,
                hint: 'Napa',
                controller: controller.nameField,
                onChanged: (_) => controller.clearError('name'),
                textCapitalization: TextCapitalization.sentences,
                error: controller.errors['name'],
              ),
            ),
            SizedBox(height: 14.w),
            Obx(
              () => LabeledTextField(
                label: Strings.medFieldDose.text,
                hint: Strings.medHintDose.text,
                controller: controller.doseField,
                onChanged: (_) => controller.clearError('dose'),
                textCapitalization: TextCapitalization.sentences,
                error: controller.errors['dose'],
              ),
            ),
            SizedBox(height: 14.w),
            const _Times(),
            SizedBox(height: 14.w),
            Obx(
              () => ChoiceRow<FoodRelation>(
                label: Strings.medFieldFood.text,
                selected: controller.food.value,
                onChanged: (v) => controller.food.value = v,
                options: [
                  for (final f in FoodRelation.values)
                    (f, foodRelationLabel(f).text),
                ],
              ),
            ),
            SizedBox(height: 14.w),
            if (!controller.isEditing) ...[
              const _Start(),
              SizedBox(height: 14.w),
            ],
            Obx(
              () => LabeledTextField(
                label: Strings.medFieldDays.text,
                hint: Strings.medHintDays.text,
                controller: controller.daysField,
                onChanged: (_) => controller.clearError('days'),
                keyboardType: TextInputType.number,
                error: controller.errors['days'],
              ),
            ),
            SizedBox(height: 14.w),
            const _Remind(),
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
            Obx(() {
              if (!controller.notificationsOff.value) {
                return FilledButton(
                  onPressed: controller.isSaving.value ? null : controller.save,
                  child: Text(Strings.save.text),
                );
              }
              // Saved, but notifications are off: say so, then carry on.
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      Strings.medRemindDenied.text,
                      style: TextStyle(fontSize: 12.5.sp, color: scheme.error),
                    ),
                  ),
                  SizedBox(height: 10.w),
                  FilledButton(
                    onPressed: controller.finish,
                    child: Text(Strings.save.text),
                  ),
                ],
              );
            }),
            if (controller.isEditing) ...[
              SizedBox(height: 10.w),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () => _confirmStop(context),
                child: Text(Strings.medStop.text),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmStop(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(Strings.medStopTitle.text),
        content: Text(Strings.medStopBody.text),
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
            child: Text(Strings.medStop.text),
          ),
        ],
      ),
    );
    if (yes == true) await controller.stop();
  }
}

class _Times extends GetView<MedicineFormController> {
  const _Times();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    Widget preset(String label, int minutes) => Obx(() {
      final on = controller.has(minutes);
      return FilterChip(
        label: Text('$label · ${clockText(minutes, language)}'),
        labelStyle: choiceLabelStyle(context, selected: on),
        selected: on,
        selectedColor: scheme.primary.withValues(alpha: 0.15),
        backgroundColor: scheme.surface,
        side: BorderSide(color: on ? scheme.primary : scheme.outline),
        onSelected: (_) => controller.toggleTime(minutes),
      );
    });
    return Obx(() {
      final error = controller.errors['times'];
      final extra = [
        for (final t in controller.times)
          if (t != morningTime && t != noonTime && t != nightTime) t,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.medFieldTimes.text),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.w,
            children: [
              preset(Strings.medMorning.text, morningTime),
              preset(Strings.medNoon.text, noonTime),
              preset(Strings.medNight.text, nightTime),
              for (final t in extra)
                InputChip(
                  label: Text(clockText(t, language)),
                  labelStyle: choiceLabelStyle(context, selected: true),
                  backgroundColor: scheme.surface,
                  side: BorderSide(color: scheme.primary),
                  onDeleted: () => controller.toggleTime(t),
                ),
              ActionChip(
                avatar: Icon(Icons.add, size: 16.w),
                label: Text(Strings.medAddTime.text),
                backgroundColor: scheme.surface,
                side: BorderSide(color: scheme.outline),
                onPressed: () async {
                  final m = await pickClockTime(context, 12 * 60);
                  if (m != null) controller.addTime(m);
                },
              ),
            ],
          ),
          if (error != null) FieldError(error),
        ],
      );
    });
  }
}

class _Start extends GetView<MedicineFormController> {
  const _Start();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final today = controller.clock.today();
      return PickerBox(
        label: Strings.medFieldStart.text,
        value: DateText.field(controller.start.value, today, language),
        onTap: () async {
          // A medicine may start today or in the next months.
          final current = controller.start.value;
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime(current.year, current.month, current.day),
            firstDate: DateTime(
              today.year,
              today.month,
              today.day,
            ).subtract(const Duration(days: 60)),
            lastDate: DateTime(today.year + 1, today.month, today.day),
          );
          if (picked != null) {
            controller.start.value = CalendarDay(
              picked.year,
              picked.month,
              picked.day,
            );
          }
        },
      );
    });
  }
}

class _Remind extends GetView<MedicineFormController> {
  const _Remind();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              Strings.medFieldRemind.text,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
            ),
            value: controller.remind.value,
            onChanged: (v) => controller.remind.value = v,
          ),
          if (controller.remind.value)
            Text(
              Strings.medRemindOnNote.text,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
