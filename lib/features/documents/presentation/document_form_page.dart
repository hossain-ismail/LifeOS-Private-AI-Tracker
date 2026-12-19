import '../../../app/edition.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/page_header.dart';
import '../../health/presentation/health_form_page.dart';
import '../domain/document.dart';
import 'document_form_controller.dart';
import 'document_labels.dart';

/// Add a document, or change or delete one.
class DocumentFormPage extends GetView<DocumentFormController> {
  const DocumentFormPage({super.key});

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
                  ? Strings.documentFormEdit.text
                  : Strings.documentFormAdd.text,
            ),
            SizedBox(height: 16.w),
            Obx(
              () => ChoiceRow<DocumentType>(
                label: Strings.documentFieldType.text,
                selected: controller.type.value,
                onChanged: controller.setType,
                options: [
                  for (final t in DocumentType.values)
                    if (Edition.medical || t == DocumentType.note)
                      (t, documentTypeLabel(t).text),
                ],
              ),
            ),
            SizedBox(height: 14.w),
            Obx(
              () => LabeledTextField(
                label: Strings.documentFieldTitle.text,
                hint: Strings.documentHintTitle.text,
                controller: controller.titleField,
                onChanged: (_) => controller.clearError('title'),
                error: controller.errors['title'],
              ),
            ),
            SizedBox(height: 14.w),
            Obx(() {
              final error = controller.errors['body'];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FieldLabel(Strings.documentFieldBody.text),
                  Semantics(
                    label: Strings.documentFieldBody.text,
                    child: FieldBox(
                      child: TextField(
                        controller: controller.bodyField,
                        onChanged: (_) => controller.clearError('body'),
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 8,
                        maxLines: 20,
                        style: fieldTextStyle(context),
                        cursorColor: scheme.primary,
                        decoration: InputDecoration.collapsed(
                          hintText: Strings.documentHintBody.text,
                          hintStyle: fieldTextStyle(context)
                              .copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                  if (error != null) FieldError(error),
                ],
              );
            }),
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
                child: Text(Strings.documentDelete.text),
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
        title: Text(Strings.documentDeleteTitle.text),
        content: Text(Strings.documentDeleteBody.text),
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
