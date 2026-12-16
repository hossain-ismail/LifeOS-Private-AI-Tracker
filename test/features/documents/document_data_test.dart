import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/documents/data/document_repository_impl.dart';
import 'package:lifeos/features/documents/domain/document.dart';
import 'package:lifeos/features/documents/domain/document_query.dart';
import 'package:lifeos/features/documents/domain/document_use_cases.dart';

/// The real repository on a real (in-memory) SQLite, through the use cases.
void main() {
  late AppDatabase db;
  late DocumentRepositoryImpl repo;
  late AddDocument add;
  late UpdateDocument update;
  late DeleteDocument delete;
  late SearchDocuments search;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DocumentRepositoryImpl(db.documentDao);
    add = AddDocument(repo);
    update = UpdateDocument(repo);
    delete = DeleteDocument(repo);
    final lexicon = DocumentLexicon.parse(
      File('assets/documents/synonyms.json').readAsStringSync(),
    );
    search = SearchDocuments(repo, DocumentQueryBuilder(lexicon));
  });
  tearDown(() => db.close());

  DocumentDraft draft(
    String title,
    String body, [
    DocumentType t = DocumentType.note,
  ]) => DocumentDraft(title: title, type: t, body: body);

  Future<int> chunkRows() async =>
      (await db
              .customSelect('SELECT COUNT(*) AS n FROM document_chunks')
              .getSingle())
          .read<int>('n');

  test('an added document is stored trimmed and can be read back', () async {
    final d = await add(
      draft(
        '  Dr Rahman  ',
        '  Take Napa 500 twice daily.  ',
        DocumentType.prescription,
      ),
    );
    expect(d.title, 'Dr Rahman');
    expect(d.body, 'Take Napa 500 twice daily.');
    expect(d.type, DocumentType.prescription);
    expect((await repo.byId(d.id))!.title, 'Dr Rahman');
  });

  test('an invalid document is refused and nothing is stored', () async {
    await expectLater(
      add(draft('', 'x')),
      throwsA(
        isA<DocumentsException>().having(
          (e) => e.problem,
          'problem',
          DocumentProblem.titleEmpty,
        ),
      ),
    );
    expect(await db.select(db.documents).get(), isEmpty);
    expect(await chunkRows(), 0);
  });

  test('the list is newest change first', () async {
    final a = await add(draft('A', 'one'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final b = await add(draft('B', 'two'));
    expect((await repo.watchAll().first).map((d) => d.id), [b.id, a.id]);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await update(a.id, draft('A', 'one edited'));
    expect((await repo.watchAll().first).map((d) => d.id), [a.id, b.id]);
  });

  test('search finds a passage by a word in it', () async {
    await add(
      draft('Dr Rahman', 'Napa 500 twice daily. Repeat the test in 3 months.'),
    );
    final hits = await search('What dose of napa?');
    expect(hits.single.title, 'Dr Rahman');
    expect(hits.single.passage, contains('Napa 500'));
  });

  test('search finds by synonym: "pressure" finds "BP"', () async {
    await add(draft('Checkup', 'BP 130/85, advised less salt.'));
    expect(await search('what is my pressure'), hasLength(1));
  });

  test('search finds Bangla text, also with a suffix', () async {
    await add(draft('রিপোর্ট', 'রক্তচাপ ১৩০/৮৫। প্রতিদিন একটি ওষুধ খাবেন।'));
    expect(await search('আমার রক্তচাপের কথা'), hasLength(1));
    expect(await search('ওষুধ কখন খাব?'), hasLength(1));
  });

  test('Bangla words are not broken into pieces', () async {
    await add(draft('নোট', 'কিডনি পরীক্ষা'));
    // A different word that shares only the first letters must not match.
    expect(await search('কিছু'), isEmpty);
  });

  test('the best match comes first, even when a weaker one is newer', () async {
    await add(draft('Strong', 'sugar sugar sugar fasting sugar'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await add(draft('Weak', 'sugar'));
    final hits = await search('sugar', limit: 2);
    expect(hits.first.title, 'Strong');
  });

  test('passages are stored in order from zero', () async {
    await add(
      draft(
        'Long',
        List.generate(
          12,
          (i) =>
              'Line number $i is here and has quite a few words in it to fill space.',
        ).join('\n'),
      ),
    );
    final rows = await db
        .customSelect('SELECT position FROM document_chunks ORDER BY rowid')
        .get();
    expect([
      for (final r in rows) int.parse('${r.data['position']}'),
    ], List.generate(rows.length, (i) => i));
    expect(rows.length, greaterThan(1));
  });

  test('the limit is respected', () async {
    for (var i = 0; i < 5; i++) {
      await add(draft('D$i', 'napa tablet $i'));
    }
    expect(await search('napa', limit: 2), hasLength(2));
    expect(await search('napa'), hasLength(3));
  });

  test(
    'nothing to search for, or nothing found, gives an empty list',
    () async {
      await add(draft('A', 'napa'));
      expect(await search('what is this?'), isEmpty);
      expect(await search('cholesterol'), isEmpty);
    },
  );

  test('search text typed by the user cannot break the query', () async {
    await add(draft('A', 'napa'));
    expect(await search('napa" OR ( NEAR'), hasLength(1));
    expect(await search('*** ^ "'), isEmpty);
  });

  test(
    'a long document is split into passages and the right one is found',
    () async {
      final body = [
        for (var i = 0; i < 30; i++)
          'Line $i about nothing in particular here.',
        'The thyroid result was normal.',
      ].join('\n');
      await add(draft('Big', body));
      expect(await chunkRows(), greaterThan(3));
      final hits = await search('thyroid');
      expect(hits.single.passage, contains('thyroid'));
      expect(hits.single.passage.length, lessThanOrEqualTo(400));
    },
  );

  test('editing replaces the old passages', () async {
    final d = await add(draft('A', 'old napa text'));
    await update(d.id, draft('A', 'new insulin text'));
    expect(await search('napa'), isEmpty);
    expect(await search('insulin'), hasLength(1));
    expect(await chunkRows(), 1);
  });

  test('editing a missing document says so', () async {
    await expectLater(
      update('nope', draft('A', 'b')),
      throwsA(
        isA<DocumentsException>().having((e) => e.notFound, 'notFound', isTrue),
      ),
    );
  });

  test(
    'deleting removes the document and every passage, leaving no copy',
    () async {
      final a = await add(draft('A', 'napa one\n\nnapa two'));
      await add(draft('B', 'napa three'));
      await delete(a.id);
      expect(await repo.byId(a.id), isNull);
      expect((await search('napa')).map((h) => h.title), ['B']);
      expect(await chunkRows(), 1);
      final raw = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM document_chunks WHERE content LIKE '%one%' OR content LIKE '%two%'",
          )
          .getSingle();
      expect(raw.read<int>('n'), 0);
      expect((await db.select(db.documents).get()).length, 1);
    },
  );

  test('a save that fails leaves no stray passages', () async {
    DocumentsCompanion row() => DocumentsCompanion.insert(
      id: const Value('same'),
      title: 'T',
      docType: DocumentType.note,
      body: 'b',
    );
    await db.documentDao.insertWithChunks(row(), 'same', ['first passage']);
    // The same id again: the document row is refused, so the passage must not
    // be written either.
    await expectLater(
      db.documentDao.insertWithChunks(row(), 'same', ['second passage']),
      throwsA(anything),
    );
    expect(await chunkRows(), 1);
    expect(await search('second'), isEmpty);
  });
}
