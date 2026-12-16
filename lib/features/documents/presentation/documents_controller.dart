import 'dart:async';

import 'package:get/get.dart';

import '../../finance/presentation/user_context.dart';
import '../domain/document.dart';
import '../domain/document_use_cases.dart';

/// State of the My documents list: every document, newest change first.
class DocumentsController extends GetxController {
  DocumentsController({
    required WatchDocuments watchDocuments,
    required UserContext context,
  }) : _watch = watchDocuments,
       context = context;

  final WatchDocuments _watch;
  final UserContext context;

  final RxList<Document> items = <Document>[].obs;
  final RxBool loaded = false.obs;
  StreamSubscription<List<Document>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _watch().listen((list) {
      items.value = list;
      loaded.value = true;
    });
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
