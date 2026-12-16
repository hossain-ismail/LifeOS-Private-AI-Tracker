import 'document.dart';

abstract class DocumentRepository {
  /// Newest first (by last change).
  Stream<List<Document>> watchAll();

  Future<Document?> byId(String id);

  /// Saves [draft] and its search [passages] together.
  Future<Document> add(DocumentDraft draft, List<String> passages);

  /// Changes a document and replaces its search [passages] together.
  Future<void> update(String id, DocumentDraft draft, List<String> passages);

  /// Really removes the document and its passages.
  Future<void> delete(String id);

  /// The best passages for an FTS5 [match] expression, best first.
  Future<List<DocumentHit>> search(String match, int limit);
}
