import '../../../app/edition.dart';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../domain/document.dart';
import '../domain/document_use_cases.dart';
import 'document_labels.dart';

/// State of the add / edit document screen.
class DocumentFormController extends GetxController {
  DocumentFormController({
    required this.addDocument,
    required this.updateDocument,
    required this.deleteDocument,
    this.editing,
    void Function()? onDone,
  }) : _onDone = onDone ?? Get.back,
       type =
           (editing?.type ??
                   (Edition.medical
                       ? DocumentType.prescription
                       : DocumentType.note))
               .obs;

  final AddDocument addDocument;
  final UpdateDocument updateDocument;
  final DeleteDocument deleteDocument;
  final Document? editing;
  final void Function() _onDone;

  bool get isEditing => editing != null;

  final Rx<DocumentType> type;
  late final TextEditingController titleField;
  late final TextEditingController bodyField;
  final RxMap<String, String> errors = <String, String>{}.obs;
  final RxBool isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    titleField = TextEditingController(text: editing?.title ?? '');
    bodyField = TextEditingController(text: editing?.body ?? '');
  }

  void setType(DocumentType t) => type.value = t;

  void clearError(String key) => errors.remove(key);

  String _digits(int n) => NumberText.digits('$n', currentLanguage());

  Future<void> save() async {
    if (isSaving.value) return;
    errors.clear();
    final draft = DocumentDraft(
      title: titleField.text,
      type: type.value,
      body: bodyField.text,
    );
    final problem = checkDocument(draft);
    if (problem != null) {
      _showProblem(problem);
      return;
    }
    isSaving.value = true;
    try {
      if (isEditing) {
        await updateDocument(editing!.id, draft);
      } else {
        await addDocument(draft);
      }
      _onDone();
    } on DocumentsException catch (e) {
      if (e.problem != null) {
        _showProblem(e.problem!);
      } else {
        errors['general'] = Strings.documentErrNotFound.text;
      }
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  void _showProblem(DocumentProblem p) {
    final key =
        p == DocumentProblem.titleEmpty || p == DocumentProblem.titleTooLong
        ? 'title'
        : 'body';
    errors[key] = documentProblemMessage(p, _digits);
  }

  Future<void> delete() async {
    final d = editing;
    if (d == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteDocument(d.id);
      _onDone();
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    titleField.dispose();
    bodyField.dispose();
    super.onClose();
  }
}
