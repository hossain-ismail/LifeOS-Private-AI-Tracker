import '../../../app/edition.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/document.dart';
import 'document_labels.dart';
import 'documents_controller.dart';

void openDocumentForm({Document? document}) => Get.toNamed<void>(
  AppRoutes.documentForm,
  arguments: {'document': document},
);

/// My documents: the prescriptions, reports and notes the user keeps, which
/// the chat can answer questions from.
class DocumentsPage extends GetView<DocumentsController> {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(side, 16.w, side, 96.w),
              children: [
                PageHeader(title: Strings.settingsDocuments.text),
                SizedBox(height: 8.w),
                Text(
                  Strings.documentsPrivacy.text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 14.w),
                const _List(),
              ],
            ),
            PositionedDirectional(
              end: side,
              bottom: 16.w,
              child: AddFab(
                label: Strings.documentsAddLabel.text,
                onTap: openDocumentForm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends GetView<DocumentsController> {
  const _List();

  @override
  Widget build(BuildContext context) => Obx(() {
    final scheme = Theme.of(context).colorScheme;
    if (!controller.loaded.value) return const SizedBox.shrink();
    final items = controller.items.toList();
    if (items.isEmpty) {
      return SoftCard(
        padding: EdgeInsets.all(18.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.documentsEmptyTitle.text,
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 6.w),
            Text(
              (Edition.medical
                      ? Strings.documentsEmptyBody
                      : Strings.documentsEmptyBodyPlay)
                  .text,
              style: TextStyle(
                fontSize: 13.sp,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    final clock = controller.context.clock.value;
    final today = clock.today();
    final language = currentLanguage();
    return Column(
      children: [
        for (final d in items)
          Padding(
            padding: EdgeInsets.only(bottom: 10.w),
            child: _Row(
              document: d,
              when: DateText.dayMonth(
                clock.dayOf(d.updatedAt),
                today,
                language,
              ),
            ),
          ),
      ],
    );
  });
}

class _Row extends StatelessWidget {
  const _Row({required this.document, required this.when});

  final Document document;
  final String when;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: document.title,
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => openDocumentForm(document: document),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tapSize()),
          child: SoftCard(
            padding: EdgeInsets.all(14.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToneIcon(
                  icon: _typeIcon(document.type),
                  color: _typeColor(document.type),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.w),
                      Text(
                        '${documentTypeLabel(document.type).text} · $when',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: 6.w),
                      Text(
                        document.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _typeIcon(DocumentType t) => switch (t) {
  DocumentType.prescription => Icons.description_outlined,
  DocumentType.report => Icons.monitor_heart_outlined,
  DocumentType.note => Icons.sticky_note_2_outlined,
};

Color _typeColor(DocumentType t) => switch (t) {
  DocumentType.prescription => AppColors.health,
  DocumentType.report => AppColors.indigo,
  DocumentType.note => AppColors.amber,
};
