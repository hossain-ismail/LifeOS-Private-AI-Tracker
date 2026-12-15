import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../domain/time_entry.dart';
import '../domain/time_rules.dart';
import 'time_form_controller.dart';
import 'time_labels.dart';

/// S13: log time, or change or delete a log line.
class TimeFormPage extends GetView<TimeFormController> {
  const TimeFormPage({super.key});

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
                  ? Strings.timeFormEdit.text
                  : Strings.timeFormAdd.text,
            ),
            SizedBox(height: 16.w),
            const _DurationSection(),
            SizedBox(height: 16.w),
            const _CategorySection(),
            SizedBox(height: 16.w),
            const _TopicSection(),
            SizedBox(height: 14.w),
            const _DateField(),
            SizedBox(height: 14.w),
            const _NoteField(),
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
                onPressed: controller.isSaving.value
                    ? null
                    : () => controller.save(
                        askMerge: (e) => _askMerge(context, e),
                        askOver: (total) => _askOver(context, total),
                      ),
                child: Text(Strings.save.text),
              ),
            ),
            if (controller.isEditing) ...[
              SizedBox(height: 10.w),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () => _confirmDelete(context),
                child: Text(Strings.timeDelete.text),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<MergeChoice> _askMerge(
    BuildContext context,
    TimeEntry existing,
  ) async {
    final category = controller.categories.firstWhereOrNull(
      (c) => c.id == existing.categoryId,
    );
    final choice = await showDialog<MergeChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        // Title, text and buttons scroll together, so every button can be
        // reached on a small screen or with large text.
        scrollable: true,
        title: Text(Strings.timeMergeTitle.text),
        content: Text(
          Strings.timeMergeBody.withParams({
            'topic': existing.topic,
            'time': DurationText.format(existing.minutes, currentLanguage()),
            'category': category == null ? '' : activityLabel(category),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(MergeChoice.cancel),
            child: Text(Strings.cancel.text),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(MergeChoice.separate),
            child: Text(Strings.timeMergeSeparate.text),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(MergeChoice.addToIt),
            child: Text(Strings.timeMergeAdd.text),
          ),
        ],
      ),
    );
    return choice ?? MergeChoice.cancel;
  }

  Future<bool> _askOver(BuildContext context, int total) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        // Title, text and buttons scroll together, so every button can be
        // reached on a small screen or with large text.
        scrollable: true,
        title: Text(Strings.timeOverTitle.text),
        content: Text(
          Strings.timeOverBody.withParams({
            'total': DurationText.format(total, currentLanguage()),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(Strings.timeOverBack.text),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(Strings.timeOverSave.text),
          ),
        ],
      ),
    );
    return yes ?? false;
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        // Title, text and buttons scroll together, so every button can be
        // reached on a small screen or with large text.
        scrollable: true,
        title: Text(Strings.timeDeleteTitle.text),
        content: Text(Strings.timeDeleteBody.text),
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

class _DurationSection extends GetView<TimeFormController> {
  const _DurationSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      final error = controller.durationError.value;
      // Shows what the typed text is understood as, before saving.
      final understood = controller.minutes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(Strings.timeFieldDuration.text),
          Semantics(
            label: Strings.timeFieldDuration.text,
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
              child: TextField(
                controller: controller.durationField,
                onChanged: controller.setDuration,
                textInputAction: TextInputAction.done,
                cursorColor: scheme.primary,
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
                decoration: InputDecoration.collapsed(
                  hintText: Strings.timeHintDuration.text,
                  hintStyle: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
          if (error != null) FieldError(durationErrorText(error).text),
          if (error == null && understood != null)
            Padding(
              padding: EdgeInsets.only(top: 6.w),
              child: Text(
                '= ${DurationText.format(understood, language)}',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ),
          SizedBox(height: 10.w),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.w,
            runSpacing: 4.w,
            children: [
              for (final m in quickDurations)
                ActionChip(
                  label: Text(DurationText.format(m, language)),
                  backgroundColor: scheme.surface,
                  side: BorderSide(color: scheme.outline),
                  onPressed: () => controller.useQuickDuration(m),
                ),
            ],
          ),
        ],
      );
    });
  }
}

class _CategorySection extends GetView<TimeFormController> {
  const _CategorySection();

  Future<void> _addCategory(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => _NewCategoryDialog(create: controller.createCategory),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final contentWidth = ContentWidth.availableWidth(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final perRow = scale > 1.4 ? 3 : 4;
    const gap = 8.0;
    final tileWidth = (contentWidth - gap * (perRow - 1)) / perRow;

    Widget tile({
      required String label,
      required IconData icon,
      required Color color,
      required bool selected,
      required VoidCallback onTap,
    }) => SizedBox(
      width: tileWidth,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.w),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: 76.w),
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.w),
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: 0.12) : scheme.surface,
              borderRadius: BorderRadius.circular(14.w),
              border: Border.all(
                color: selected ? color : scheme.outline,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22.w, color: color),
                SizedBox(height: 4.w),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Obx(() {
      final selected = controller.categoryId.value;
      final error = controller.categoryError.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.txFieldCategory.text),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final c in controller.categories)
                tile(
                  label: activityLabel(c),
                  icon: activityIcon(c.iconKey),
                  color: Color(c.colorValue),
                  selected: c.id == selected,
                  onTap: () => controller.setCategory(c.id),
                ),
              tile(
                label: Strings.timeNewCategory.text,
                icon: Icons.add,
                color: scheme.primary,
                selected: false,
                onTap: () => _addCategory(context),
              ),
            ],
          ),
          if (error != null) FieldError(timeErrorMessage(error)),
        ],
      );
    });
  }
}

class _TopicSection extends GetView<TimeFormController> {
  const _TopicSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final error = controller.topicError.value;
      final suggestions = controller.topicSuggestions;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledTextField(
            label: Strings.timeFieldTopic.text,
            hint: Strings.timeHintTopic.text,
            controller: controller.topicField,
            onChanged: controller.setTopic,
            textCapitalization: TextCapitalization.sentences,
            error: error == null ? null : timeErrorMessage(error),
          ),
          if (suggestions.isNotEmpty) ...[
            SizedBox(height: 8.w),
            Wrap(
              spacing: 8.w,
              runSpacing: 4.w,
              children: [
                for (final t in suggestions)
                  ActionChip(
                    label: Text(t),
                    backgroundColor: scheme.surface,
                    side: BorderSide(color: scheme.outline),
                    onPressed: () => controller.useTopic(t),
                  ),
              ],
            ),
          ],
        ],
      );
    });
  }
}

class _DateField extends GetView<TimeFormController> {
  const _DateField();

  Future<void> _pick(BuildContext context) async {
    final today = controller.clock.today();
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
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      final today = controller.clock.today();
      final error = controller.dateError.value;
      final value = DateText.field(controller.day.value, today, language);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.txFieldDate.text),
          Semantics(
            button: true,
            label: Strings.txFieldDate.text,
            value: value,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(14.w),
              onTap: () => _pick(context),
              child: FieldBox(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(value, style: fieldTextStyle(context)),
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
          if (error != null) FieldError(timeErrorMessage(error)),
        ],
      );
    });
  }
}

class _NoteField extends GetView<TimeFormController> {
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
        textCapitalization: TextCapitalization.sentences,
        error: error == null ? null : timeErrorMessage(error),
      );
    });
  }
}

/// Asks for the name of a new category. It owns its text box, so the box is
/// only thrown away once the dialog is really gone.
class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog({required this.create});

  /// Returns the problem to show, or null when the category was added.
  final Future<TimeError?> Function(String name) create;

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final TextEditingController _field = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final problem = await widget.create(_field.text);
    if (!mounted) return;
    if (problem == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = timeErrorMessage(problem));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(Strings.timeNewCategoryTitle.text),
      content: TextField(
        controller: _field,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: Strings.timeCategoryName.text,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(Strings.cancel.text),
        ),
        FilledButton(onPressed: _submit, child: Text(Strings.categoryAdd.text)),
      ],
    );
  }
}
