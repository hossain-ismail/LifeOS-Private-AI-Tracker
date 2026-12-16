import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../../shared/widgets/choice_style.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../domain/health_record.dart';
import 'health_form_controller.dart';
import 'health_labels.dart';

/// S16: add or change one health record. The fields depend on the kind.
class HealthFormPage extends GetView<HealthFormController> {
  const HealthFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    final kind = controller.kind;
    final title =
        (controller.isEditing ? Strings.healthFormEdit : Strings.healthFormAdd)
            .withParams({'kind': kindLabel(kind).text});
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            PageHeader(title: title),
            SizedBox(height: 16.w),
            ..._kindFields(kind),
            if (kind != HealthKind.sleep) ...[
              SizedBox(height: 14.w),
              const _WhenFields(),
            ] else ...[
              SizedBox(height: 14.w),
              const _SleepFields(),
            ],
            SizedBox(height: 14.w),
            _TextBox(
              keyName: 'note',
              label: Strings.txFieldNote.text,
              hint: Strings.txHintNote.text,
              keyboard: TextInputType.text,
              capitalize: TextCapitalization.sentences,
            ),
            SizedBox(height: 20.w),
            Obx(() {
              final message = controller.errors['general'];
              return message == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: EdgeInsets.only(bottom: 10.w),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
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
                child: Text(Strings.healthDelete.text),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _kindFields(HealthKind kind) {
    Widget gap() => SizedBox(height: 14.w);
    switch (kind) {
      case HealthKind.bp:
        return [
          _TextBox(
            keyName: 'systolic',
            label: Strings.healthFieldSystolic.text,
            hint: '120',
          ),
          gap(),
          _TextBox(
            keyName: 'diastolic',
            label: Strings.healthFieldDiastolic.text,
            hint: '80',
          ),
          gap(),
          _TextBox(
            keyName: 'pulse',
            label: Strings.healthFieldPulse.text,
            hint: '72',
          ),
        ];
      case HealthKind.glucose:
        return [
          const _GlucoseUnitChoice(),
          gap(),
          _TextBox(
            keyName: 'value',
            label: Strings.healthFieldGlucose.text,
            hint: '95',
            decimal: true,
          ),
          gap(),
          const _GlucoseContextChoice(),
        ];
      case HealthKind.weight:
        return [
          _TextBox(
            keyName: 'value',
            label: Strings.healthFieldWeight.text,
            hint: '72.5',
            decimal: true,
          ),
        ];
      case HealthKind.height:
        return [
          _TextBox(
            keyName: 'value',
            label: Strings.healthFieldHeight.text,
            hint: '175',
            decimal: true,
          ),
        ];
      case HealthKind.heartRate:
        return [
          _TextBox(
            keyName: 'value',
            label: Strings.healthFieldHeartRate.text,
            hint: '72',
          ),
        ];
      case HealthKind.sleep:
        return const [];
      case HealthKind.exercise:
        return [
          const _ActivityChoice(),
          gap(),
          _TextBox(
            keyName: 'duration',
            label: Strings.timeFieldDuration.text,
            hint: Strings.timeHintDuration.text,
            keyboard: TextInputType.text,
          ),
          gap(),
          const _IntensityChoice(),
          gap(),
          _TextBox(
            keyName: 'distance',
            label: Strings.healthFieldDistance.text,
            hint: '5',
            decimal: true,
          ),
          gap(),
          _TextBox(
            keyName: 'calories',
            label: Strings.healthFieldCalories.text,
            hint: Strings.healthHintCalories.text,
          ),
        ];
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(Strings.healthDeleteTitle.text),
        content: Text(Strings.healthDeleteBody.text),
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

/// A one-line text box that shows its own error.
class _TextBox extends GetView<HealthFormController> {
  const _TextBox({
    required this.keyName,
    required this.label,
    required this.hint,
    this.decimal = false,
    this.keyboard,
    this.capitalize = TextCapitalization.none,
  });

  final String keyName;
  final String label;
  final String hint;
  final bool decimal;
  final TextInputType? keyboard;
  final TextCapitalization capitalize;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LabeledTextField(
        label: label,
        hint: hint,
        controller: controller.field(keyName),
        onChanged: (_) => controller.clearError(keyName),
        keyboardType:
            keyboard ?? TextInputType.numberWithOptions(decimal: decimal),
        textCapitalization: capitalize,
        error: controller.errors[keyName],
      ),
    );
  }
}

/// A row of chips to pick one value.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Wrap(
          spacing: 8.w,
          runSpacing: 6.w,
          children: [
            for (final (value, text) in options)
              ChoiceChip(
                label: Text(text),
                labelStyle: choiceLabelStyle(
                  context,
                  selected: value == selected,
                ),
                selected: value == selected,
                selectedColor: scheme.primary.withValues(alpha: 0.15),
                backgroundColor: scheme.surface,
                side: BorderSide(
                  color: value == selected ? scheme.primary : scheme.outline,
                ),
                onSelected: (_) => onChanged(value),
              ),
          ],
        ),
      ],
    );
  }
}

class _GlucoseUnitChoice extends GetView<HealthFormController> {
  const _GlucoseUnitChoice();

  @override
  Widget build(BuildContext context) => Obx(
    () => ChoiceRow<GlucoseUnit>(
      label: Strings.healthFieldUnit.text,
      selected: controller.glucoseUnit.value,
      onChanged: (v) {
        controller.glucoseUnit.value = v;
        controller.clearError('value');
      },
      options: [for (final u in GlucoseUnit.values) (u, glucoseUnitText(u))],
    ),
  );
}

class _GlucoseContextChoice extends GetView<HealthFormController> {
  const _GlucoseContextChoice();

  @override
  Widget build(BuildContext context) => Obx(
    () => ChoiceRow<GlucoseContext>(
      label: Strings.healthFieldContext.text,
      selected: controller.glucoseContext.value,
      onChanged: (v) => controller.glucoseContext.value = v,
      options: [
        for (final c in GlucoseContext.values) (c, contextLabel(c).text),
      ],
    ),
  );
}

class _ActivityChoice extends GetView<HealthFormController> {
  const _ActivityChoice();

  @override
  Widget build(BuildContext context) => Obx(
    () => ChoiceRow<Activity>(
      label: Strings.healthFieldActivity.text,
      selected: controller.activity.value,
      onChanged: (v) => controller.activity.value = v,
      options: [for (final a in Activity.values) (a, exerciseLabel(a).text)],
    ),
  );
}

class _IntensityChoice extends GetView<HealthFormController> {
  const _IntensityChoice();

  @override
  Widget build(BuildContext context) => Obx(
    () => ChoiceRow<Intensity>(
      label: Strings.healthFieldIntensity.text,
      selected: controller.intensity.value,
      onChanged: (v) => controller.intensity.value = v,
      options: [for (final i in Intensity.values) (i, intensityLabel(i).text)],
    ),
  );
}

/// A box that shows a value and opens a picker when tapped.
class PickerBox extends StatelessWidget {
  const PickerBox({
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
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(14.w),
            onTap: onTap,
            child: FieldBox(
              child: Row(
                children: [
                  Expanded(child: Text(value, style: fieldTextStyle(context))),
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

Future<int?> pickClockTime(BuildContext context, int current) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    // AM and PM, like the times the app shows.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
      child: child!,
    ),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}

Future<CalendarDay?> pickDayFor(
  BuildContext context, {
  required CalendarDay today,
  required CalendarDay current,
}) async {
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime(current.year, current.month, current.day),
    firstDate: DateTime(2000),
    lastDate: DateTime(today.year, today.month, today.day),
  );
  return picked == null
      ? null
      : CalendarDay(picked.year, picked.month, picked.day);
}

/// The day and the time of day of a measurement.
class _WhenFields extends GetView<HealthFormController> {
  const _WhenFields();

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
            today: controller.clock.today(),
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

/// Side by side when each half is wide enough, one above the other when not.
Widget sideBySide(BuildContext context, Widget a, Widget b) {
  final half = (ContentWidth.availableWidth(context) - 12) / 2;
  final scale = MediaQuery.textScalerOf(context).scale(1);
  if (half >= 140 * scale) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      a,
      SizedBox(height: 14.w),
      b,
    ],
  );
}

class _SleepFields extends GetView<HealthFormController> {
  const _SleepFields();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final today = controller.clock.today();
      final dayBox = PickerBox(
        label: Strings.healthFieldWake.text,
        value: DateText.field(controller.day.value, today, language),
        onTap: () async {
          final d = await pickDayFor(
            context,
            today: controller.clock.today(),
            current: controller.day.value,
          );
          if (d != null) controller.day.value = d;
        },
      );
      final wakeBox = PickerBox(
        label: Strings.healthFieldTime.text,
        value: clockText(controller.wakeMinutes.value, language),
        error: controller.errors['time'],
        onTap: () async {
          final m = await pickClockTime(context, controller.wakeMinutes.value);
          if (m != null) {
            controller.wakeMinutes.value = m;
            controller.clearError('bed');
            controller.clearError('time');
          }
        },
      );
      final bedBox = PickerBox(
        label: Strings.healthFieldBed.text,
        value: clockText(controller.bedMinutes.value, language),
        error: controller.errors['bed'],
        onTap: () async {
          final m = await pickClockTime(context, controller.bedMinutes.value);
          if (m != null) {
            controller.bedMinutes.value = m;
            controller.clearError('bed');
          }
        },
      );
      final q = controller.quality.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          bedBox,
          SizedBox(height: 14.w),
          sideBySide(context, dayBox, wakeBox),
          SizedBox(height: 14.w),
          FieldLabel(Strings.healthFieldQuality.text),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.w,
            children: [
              for (var i = 1; i <= 5; i++)
                ChoiceChip(
                  label: Text(NumberText.digits('$i', language)),
                  labelStyle: choiceLabelStyle(context, selected: q == i),
                  selected: q == i,
                  selectedColor: scheme.primary.withValues(alpha: 0.15),
                  backgroundColor: scheme.surface,
                  side: BorderSide(
                    color: q == i ? scheme.primary : scheme.outline,
                  ),
                  // Tapping the chosen number again clears it (it is optional).
                  onSelected: (_) =>
                      controller.quality.value = q == i ? null : i,
                ),
            ],
          ),
        ],
      );
    });
  }
}
