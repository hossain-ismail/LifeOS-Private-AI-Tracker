import 'document.dart';
import 'document_chunker.dart';
import 'document_query.dart';
import 'document_repository.dart';

class DocumentsException implements Exception {
  const DocumentsException(this.problem);
  final DocumentProblem? problem;

  /// True when the document no longer exists.
  bool get notFound => problem == null;
}

DocumentDraft _clean(DocumentDraft d) =>
    DocumentDraft(title: d.title.trim(), type: d.type, body: d.body.trim());

class WatchDocuments {
  const WatchDocuments(this._repository);
  final DocumentRepository _repository;

  Stream<List<Document>> call() => _repository.watchAll();
}

class AddDocument {
  const AddDocument(
    this._repository, [
    this._chunker = const DocumentChunker(),
  ]);
  final DocumentRepository _repository;
  final DocumentChunker _chunker;

  /// Throws [DocumentsException] when the draft is not acceptable.
  Future<Document> call(DocumentDraft draft) async {
    final problem = checkDocument(draft);
    if (problem != null) throw DocumentsException(problem);
    final clean = _clean(draft);
    return _repository.add(clean, _chunker.split(clean.body));
  }
}

class UpdateDocument {
  const UpdateDocument(
    this._repository, [
    this._chunker = const DocumentChunker(),
  ]);
  final DocumentRepository _repository;
  final DocumentChunker _chunker;

  Future<void> call(String id, DocumentDraft draft) async {
    final problem = checkDocument(draft);
    if (problem != null) throw DocumentsException(problem);
    if (await _repository.byId(id) == null) {
      throw const DocumentsException(null);
    }
    final clean = _clean(draft);
    await _repository.update(id, clean, _chunker.split(clean.body));
  }
}

class DeleteDocument {
  const DeleteDocument(this._repository);
  final DocumentRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}

class SearchDocuments {
  const SearchDocuments(this._repository, this._query);
  final DocumentRepository _repository;
  final DocumentQueryBuilder _query;

  /// The best passages for [question], at most [limit], best first. Empty when
  /// the question has nothing to search for or nothing matches.
  Future<List<DocumentHit>> call(String question, {int limit = 3}) async {
    final match = _query.build(question);
    if (match == null) return const [];
    return _repository.search(match, limit);
  }
}
