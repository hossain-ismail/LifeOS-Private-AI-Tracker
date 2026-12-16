import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/document_repository_impl.dart';
import 'domain/document_query.dart';
import 'domain/document_repository.dart';
import 'domain/document_use_cases.dart';

/// Creates the documents objects once the database is open. Safe to call again.
Future<void> registerDocumentsDependencies(
  AppDatabase database, {
  AssetBundle? bundle,
}) async {
  if (Get.isRegistered<DocumentRepository>()) return;
  final repository = DocumentRepositoryImpl(database.documentDao);
  final source = bundle ?? rootBundle;
  final lexicon = DocumentLexicon.parse(
    await source.loadString('assets/documents/synonyms.json'),
  );
  Get.put<DocumentRepository>(repository, permanent: true);
  Get.put(WatchDocuments(repository), permanent: true);
  Get.put(AddDocument(repository), permanent: true);
  Get.put(UpdateDocument(repository), permanent: true);
  Get.put(DeleteDocument(repository), permanent: true);
  Get.put(
    SearchDocuments(repository, DocumentQueryBuilder(lexicon)),
    permanent: true,
  );
}
