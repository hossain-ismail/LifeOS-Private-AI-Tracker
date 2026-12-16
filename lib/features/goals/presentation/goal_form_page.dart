import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../../health/presentation/health_form_page.dart';
import '../../time/presentation/time_labels.dart';
import '../domain/goal.dart';
import 'goal_form_controller.dart';
import 'goal_labels.dart';

/// Add a goal, or change how much one asks for (and delete it).
class GoalFormPage extends GetView<GoalFormController> {
  const GoalFormPage({super.key});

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
                  ? Strings.goalFormEdit.text
                  : Strings.goalFormAdd.text,
            ),
            SizedBox(height: 16.w),
            if (controller.availableMetrics.isEmpty && !controller.isEditing)
              Text(
                Strings.goalErrNoMetric.text,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              Obx(
                () => ChoiceRow<GoalMetric>(
                  label: Strings.goalFieldWhat.text,
                  selected: controller.metric.value,
                  onChanged: controller.setMetric,
                  options: [
                    for (final m
                        in controller.isEditing
                            ? [controller.metric.value]
                            : controller.availableMetrics)
                      (m, metricLabel(m).text),
                  ],
                ),
              ),
              SizedBox(height: 14.w),
              Obx(
                () => ChoiceRow<GoalPeriod>(
                  label: Strings.goalFieldPeriod.text,
                  selected: controller.period.value,
                  onChanged: controller.setPeriod,
                  options: [
                    for (final p
                        in controller.isEditing
                            ? [controller.period.value]
                            : GoalPeriod.values)
                      (p, periodLabel(p).text),
                  ],
                ),
              ),
              const _CategoryChoice(),
              SizedBox(height: 14.w),
              Obx(() {
                final error = controller.errors['target'];
                return LabeledTextField(
                  label: Strings.goalFieldTarget.text,
                  hint: controller.metric.value.isDuration
                      ? Strings.timeHintDuration.text
                      : Strings.hintOpening.text,
                  controller: controller.targetField,
                  onChanged: (_) => controller.clearError('target'),
                  keyboardType: controller.metric.value.isDuration
                      ? TextInputType.text
                      : const TextInputType.numberWithOptions(decimal: true),
                  error: error,
                );
              }),
            ],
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
                child: Text(Strings.goalDelete.text),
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
        title: Text(Strings.goalDeleteTitle.text),
        content: Text(Strings.goalDeleteBody.text),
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

/// Which time counts, for a goal on time logged: all, or one category.
class _CategoryChoice extends GetView<GoalFormController> {
  const _CategoryChoice();

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.metric.value != GoalMetric.timeLogged) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(top: 14.w),
      child: ChoiceRow<String>(
        label: Strings.goalFieldCategory.text,
        selected: controller.categoryId.value ?? '',
        onChanged: (v) => controller.setCategory(v.isEmpty ? null : v),
        options: [
          ('', Strings.goalAllTime.text),
          for (final c in controller.categories) (c.id, activityLabel(c)),
        ],
      ),
    );
  });
}
