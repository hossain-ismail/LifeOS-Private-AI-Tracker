import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/base_columns.dart';
import '../domain/document.dart';
import '../domain/document_repository.dart';
import 'document_dao.dart';

Document _document(DocumentRow r) => Document(
  id: r.id,
  title: r.title,
  type: r.docType,
  body: r.body,
  createdAt: r.createdAt,
  updatedAt: r.updatedAt,
);

class DocumentRepositoryImpl implements DocumentRepository {
  DocumentRepositoryImpl(this._dao);
  final DocumentDao _dao;

  @override
  Stream<List<Document>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(_document).toList());

  @override
  Future<Document?> byId(String id) async {
    final r = await _dao.byId(id);
    return r == null ? null : _document(r);
  }

  @override
  Future<Document> add(DocumentDraft d, List<String> passages) async {
    final id = newId();
    await _dao.insertWithChunks(
      DocumentsCompanion.insert(
        id: Value(id),
        title: d.title,
        docType: d.type,
        body: d.body,
      ),
      id,
      passages,
    );
    return (await byId(id))!;
  }

  @override
  Future<void> update(String id, DocumentDraft d, List<String> passages) =>
      _dao.updateWithChunks(
        id,
        DocumentsCompanion(
          title: Value(d.title),
          docType: Value(d.type),
          body: Value(d.body),
        ),
        passages,
      );

  @override
  Future<void> delete(String id) => _dao.deleteWithChunks(id);

  @override
  Future<List<DocumentHit>> search(String match, int limit) =>
      _dao.search(match, limit);
}
