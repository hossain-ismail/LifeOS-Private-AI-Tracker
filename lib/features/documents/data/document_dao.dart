import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/document.dart';
import 'documents_table.dart';

part 'document_dao.g.dart';

@DriftAccessor(tables: [Documents])
class DocumentDao extends DatabaseAccessor<AppDatabase>
    with _$DocumentDaoMixin {
  DocumentDao(super.attachedDatabase);

  SimpleSelectStatement<$DocumentsTable, DocumentRow> get _newestFirst =>
      select(documents)..orderBy([
        (d) => OrderingTerm.desc(d.updatedAt),
        (d) => OrderingTerm.asc(d.id),
      ]);

  Stream<List<DocumentRow>> watchAll() => _newestFirst.watch();

  Future<List<DocumentRow>> all() => _newestFirst.get();

  Future<DocumentRow?> byId(String id) =>
      (select(documents)..where((d) => d.id.equals(id))).getSingleOrNull();

  Future<void> _writeChunks(String id, List<String> chunks) async {
    for (var i = 0; i < chunks.length; i++) {
      await customInsert(
        'INSERT INTO document_chunks (document_id, position, content) '
        'VALUES (?, ?, ?)',
        variables: [
          Variable.withString(id),
          Variable.withInt(i),
          Variable.withString(chunks[i]),
        ],
      );
    }
  }

  Future<void> _deleteChunks(String id) => customUpdate(
    'DELETE FROM document_chunks WHERE document_id = ?',
    variables: [Variable.withString(id)],
  );

  /// Saves a new document and its passages together.
  Future<void> insertWithChunks(
    DocumentsCompanion row,
    String id,
    List<String> chunks,
  ) => transaction(() async {
    await into(documents).insert(row);
    await _writeChunks(id, chunks);
  });

  /// Changes a document and rebuilds its passages together.
  Future<void> updateWithChunks(
    String id,
    DocumentsCompanion changes,
    List<String> chunks,
  ) => transaction(() async {
    await (update(documents)..where((d) => d.id.equals(id))).write(
      changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
    );
    await _deleteChunks(id);
    await _writeChunks(id, chunks);
  });

  /// Really deletes the document and every passage of it.
  Future<void> deleteWithChunks(String id) => transaction(() async {
    await _deleteChunks(id);
    await (delete(documents)..where((d) => d.id.equals(id))).go();
  });

  /// The best passages for an FTS5 [match] expression, best first.
  Future<List<DocumentHit>> search(String match, int limit) async {
    final rows = await customSelect(
      'SELECT c.document_id AS document_id, c.content AS content, '
      'd.title AS title, d.doc_type AS doc_type '
      'FROM document_chunks c JOIN documents d ON d.id = c.document_id '
      'WHERE document_chunks MATCH ? '
      'ORDER BY bm25(document_chunks), d.updated_at DESC '
      'LIMIT ?',
      variables: [Variable.withString(match), Variable.withInt(limit)],
      readsFrom: {documents},
    ).get();
    return [
      for (final r in rows)
        DocumentHit(
          documentId: r.read<String>('document_id'),
          title: r.read<String>('title'),
          type: DocumentType.values.byName(r.read<String>('doc_type')),
          passage: r.read<String>('content'),
        ),
    ];
  }
}
