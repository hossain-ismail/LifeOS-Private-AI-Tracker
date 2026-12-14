import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../domain/default_categories.dart';
import 'categories_controller.dart';
import 'category_form_controller.dart';
import 'finance_labels.dart';

/// Add a category, or change its icon and colour (and its name if the user
/// made it). A built-in category can also be hidden here.
class CategoryFormPage extends GetView<CategoryFormController> {
  const CategoryFormPage({super.key});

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
                  ? Strings.categoryEdit.text
                  : Strings.categoryAdd.text,
            ),
            SizedBox(height: 16.w),
            const _NameSection(),
            SizedBox(height: 16.w),
            FieldLabel(Strings.fieldIcon.text),
            const _IconGrid(),
            SizedBox(height: 16.w),
            FieldLabel(Strings.fieldColour.text),
            const _ColourRow(),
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
              const _HideButton(),
            ],
          ],
        ),
      ),
    );
  }
}

class _NameSection extends GetView<CategoryFormController> {
  const _NameSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!controller.nameEditable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(Strings.fieldCategoryName.text),
          FieldBox(
            child: Text(
              categoryLabel(controller.editing!),
              style: fieldTextStyle(context),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: 6.w),
            child: Text(
              Strings.categoryBuiltInNote.text,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }
    return Obx(() {
      final error = controller.nameError.value;
      return LabeledTextField(
        label: Strings.fieldCategoryName.text,
        hint: Strings.hintCategoryName.text,
        controller: controller.nameField,
        onChanged: controller.setName,
        textCapitalization: TextCapitalization.words,
        error: error == null ? null : financeErrorMessage(error),
      );
    });
  }
}

class _IconGrid extends GetView<CategoryFormController> {
  const _IconGrid();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(
      () => Wrap(
        spacing: 8.w,
        runSpacing: 8.w,
        children: [
          for (final key in CategoryStyle.iconKeys)
            Semantics(
              button: true,
              selected: controller.iconKey.value == key,
              label: key.replaceAll('_', ' '),
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12.w),
                onTap: () => controller.setIcon(key),
                child: Container(
                  width: tapSize(),
                  height: tapSize(),
                  decoration: BoxDecoration(
                    color: controller.iconKey.value == key
                        ? Color(controller.colorValue.value)
                              .withValues(alpha: 0.12)
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(12.w),
                    border: Border.all(
                      color: controller.iconKey.value == key
                          ? Color(controller.colorValue.value)
                          : scheme.outline,
                      width: controller.iconKey.value == key ? 1.5 : 1,
                    ),
                  ),
                  child: Icon(
                    categoryIcon(key),
                    size: 22.w,
                    color: controller.iconKey.value == key
                        ? Color(controller.colorValue.value)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ColourRow extends GetView<CategoryFormController> {
  const _ColourRow();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(
      () => Wrap(
        spacing: 8.w,
        runSpacing: 8.w,
        children: [
          for (final value in CategoryStyle.colors)
            Semantics(
              button: true,
              selected: controller.colorValue.value == value,
              label:
                  '${Strings.fieldColour.text} '
                  '${CategoryStyle.colors.indexOf(value) + 1}',
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => controller.setColor(value),
                radius: 26.w,
                child: SizedBox(
                  width: tapSize(),
                  height: tapSize(),
                  child: Center(
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: Color(value),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: controller.colorValue.value == value
                              ? scheme.onSurface
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: controller.colorValue.value == value
                          ? Icon(Icons.check, size: 18.w, color: Colors.white)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HideButton extends GetView<CategoryFormController> {
  const _HideButton();

  @override
  Widget build(BuildContext context) {
    final hidden = controller.editing!.archived;
    return OutlinedButton(
      onPressed: controller.isSaving.value
          ? null
          : () async {
              await Get.find<CategoriesController>().setHidden(
                controller.editing!,
                hidden: !hidden,
              );
              Get.back<void>();
            },
      child: Text(
        hidden ? Strings.showCategory.text : Strings.hideCategory.text,
      ),
    );
  }
}
