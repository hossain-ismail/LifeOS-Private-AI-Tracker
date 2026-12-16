import 'package:get/get.dart';

import '../../features/documents/domain/document.dart';
import '../../features/documents/domain/document_use_cases.dart';
import '../../features/documents/presentation/document_form_controller.dart';
import '../../features/documents/presentation/documents_controller.dart';
import '../../features/finance/presentation/user_context.dart';

class DocumentsBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<DocumentsController>()) return;
    Get.lazyPut<DocumentsController>(
      () => DocumentsController(
        watchDocuments: Get.find<WatchDocuments>(),
        context: Get.find<UserContext>(),
      ),
    );
  }
}

class DocumentFormBinding extends Bindings {
  @override
  void dependencies() {
    final a = Get.arguments;
    final doc = a is Map && a['document'] is Document
        ? a['document'] as Document
        : null;
    Get.lazyPut<DocumentFormController>(
      () => DocumentFormController(
        addDocument: Get.find<AddDocument>(),
        updateDocument: Get.find<UpdateDocument>(),
        deleteDocument: Get.find<DeleteDocument>(),
        editing: doc,
      ),
    );
  }
}
