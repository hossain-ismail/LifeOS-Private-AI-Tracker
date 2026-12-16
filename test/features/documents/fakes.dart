import 'dart:async';

import 'package:lifeos/core/database/tables/base_columns.dart';
import 'package:lifeos/features/documents/domain/document.dart';
import 'package:lifeos/features/documents/domain/document_repository.dart';

/// In memory. Search is a plain "contains any term" so screens can be tested
/// without a database; the real ranking is tested against SQLite.
class FakeDocumentRepository implements DocumentRepository {
  final List<Document> items = [];
  final Map<String, List<String>> passages = {};
  final _changes = StreamController<void>.broadcast();
  DateTime Function() now = DateTime.now;

  @override
  Stream<List<Document>> watchAll() async* {
    yield _sorted();
    await for (final _ in _changes.stream) {
      yield _sorted();
    }
  }

  List<Document> _sorted() =>
      items.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<Document?> byId(String id) async {
    for (final d in items) {
      if (d.id == id) return d;
    }
    return null;
  }

  @override
  Future<Document> add(DocumentDraft d, List<String> p) async {
    final doc = Document(
      id: newId(),
      title: d.title,
      type: d.type,
      body: d.body,
      createdAt: now(),
      updatedAt: now(),
    );
    items.add(doc);
    passages[doc.id] = p;
    _changes.add(null);
    return doc;
  }

  @override
  Future<void> update(String id, DocumentDraft d, List<String> p) async {
    final i = items.indexWhere((x) => x.id == id);
    items[i] = Document(
      id: id,
      title: d.title,
      type: d.type,
      body: d.body,
      createdAt: items[i].createdAt,
      updatedAt: now(),
    );
    passages[id] = p;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    items.removeWhere((x) => x.id == id);
    passages.remove(id);
    _changes.add(null);
  }

  /// The last match expression asked for.
  String? lastMatch;

  @override
  Future<List<DocumentHit>> search(String match, int limit) async {
    lastMatch = match;
    final terms = RegExp(r'"([^"]+)"')
        .allMatches(match)
        .map((m) => m[1]!.toLowerCase())
        .toList();
    final hits = <DocumentHit>[];
    for (final d in items) {
      for (final p in passages[d.id] ?? const <String>[]) {
        if (terms.any(p.toLowerCase().contains)) {
          hits.add(
            DocumentHit(
              documentId: d.id,
              title: d.title,
              type: d.type,
              passage: p,
            ),
          );
        }
      }
    }
    return hits.take(limit).toList();
  }
}
