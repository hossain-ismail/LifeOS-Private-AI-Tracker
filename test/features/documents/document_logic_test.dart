import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/documents/domain/document.dart';
import 'package:lifeos/features/documents/domain/document_chunker.dart';
import 'package:lifeos/features/documents/domain/document_query.dart';

void main() {
  group('checkDocument', () {
    DocumentDraft d({String title = 'Dr Rahman', String body = 'Take rest.'}) =>
        DocumentDraft(title: title, type: DocumentType.note, body: body);

    test('a good document passes', () => expect(checkDocument(d()), isNull));
    test('blank title or body is refused', () {
      expect(checkDocument(d(title: '   ')), DocumentProblem.titleEmpty);
      expect(checkDocument(d(body: ' \n ')), DocumentProblem.bodyEmpty);
    });
    test('the limits are inclusive', () {
      expect(checkDocument(d(title: 'a' * 80)), isNull);
      expect(checkDocument(d(title: 'a' * 81)), DocumentProblem.titleTooLong);
      expect(checkDocument(d(body: 'a' * 20000)), isNull);
      expect(checkDocument(d(body: 'a' * 20001)), DocumentProblem.bodyTooLong);
    });
    test('spaces around the text do not count', () {
      expect(checkDocument(d(title: ' ${'a' * 80} ')), isNull);
    });
  });

  group('DocumentChunker', () {
    const chunker = DocumentChunker(maxLength: 40);

    test('short text is one passage', () {
      expect(chunker.split('Take one tablet daily.'), [
        'Take one tablet daily.',
      ]);
    });
    test('empty and blank text give nothing', () {
      expect(chunker.split(''), isEmpty);
      expect(chunker.split(' \n\n  '), isEmpty);
    });
    test('a blank line starts a new passage', () {
      expect(chunker.split('Napa 500\n\nCalcium'), ['Napa 500', 'Calcium']);
    });
    test('short lines are joined while they fit', () {
      expect(chunker.split('Napa 500\nTwice daily'), ['Napa 500 Twice daily']);
    });
    test('a long paragraph is cut at sentence ends', () {
      final out = const DocumentChunker(
        maxLength: 30,
      ).split('Take rest today. Drink more water daily. Come back in a week.');
      expect(out, [
        'Take rest today.',
        'Drink more water daily.',
        'Come back in a week.',
      ]);
    });
    test('Bangla sentence end (দাড়ি) is a cut point', () {
      final out = const DocumentChunker(maxLength: 30).split(
        'প্রতিদিন একটি ট্যাবলেট খাবেন। রাতে খাবার পরে। এক সপ্তাহ পর আসবেন।',
      );
      expect(out.length, greaterThan(1));
      expect(out.first.endsWith('।'), isTrue);
    });
    test('a sentence with no break is cut at a space, never mid-word', () {
      final out = chunker.split(
        'alpha beta gamma delta epsilon zeta eta theta iota kappa',
      );
      for (final p in out) {
        expect(p.length, lessThanOrEqualTo(40));
      }
      expect(
        out.join(' '),
        'alpha beta gamma delta epsilon zeta eta theta iota kappa',
      );
    });
    test('one huge word is still cut so nothing is lost', () {
      final out = chunker.split('x' * 100);
      expect(out.every((p) => p.length <= 40), isTrue);
      expect(out.join(), 'x' * 100);
    });
    test('two sentences that fill the limit exactly share a passage', () {
      // 16 + 1 + 23 = 40 characters.
      expect(chunker.split('Take rest today. Drink more water daily.'), [
        'Take rest today. Drink more water daily.',
      ]);
    });
    test('a line already half the limit ends its passage', () {
      // 29 characters is over half of 40, so the next line starts a new passage.
      expect(chunker.split('aaaa bbbb cccc dddd eeee ffff\nxx'), [
        'aaaa bbbb cccc dddd eeee ffff',
        'xx',
      ]);
    });
    test('Bangla sentences are cut exactly at the দাড়ি', () {
      expect(
        const DocumentChunker(maxLength: 30).split(
          'প্রতিদিন একটি ট্যাবলেট খাবেন। রাতে খাবার পরে। এক সপ্তাহ পর আসবেন।',
        ),
        [
          'প্রতিদিন একটি ট্যাবলেট খাবেন।',
          'রাতে খাবার পরে।',
          'এক সপ্তাহ পর আসবেন।',
        ],
      );
    });
    test('every word survives', () {
      const text =
          'Blood pressure 130/85 today.\nSugar fasting 6.5.\n\nRepeat in 3 months. Avoid salt.';
      final out = const DocumentChunker(maxLength: 25).split(text);
      expect(
        out.join(' ').replaceAll(RegExp(r'\s+'), ' '),
        text.replaceAll(RegExp(r'\s+'), ' '),
      );
    });
  });

  group('DocumentQueryBuilder', () {
    final lexicon = DocumentLexicon.parse(
      File('assets/documents/synonyms.json').readAsStringSync(),
    );
    final b = DocumentQueryBuilder(lexicon);

    test('filler words are dropped', () {
      expect(b.keywords('What did the doctor say about my sugar?'), [
        'doctor',
        'sugar',
      ]);
    });
    test('a question of only filler words has no query', () {
      expect(b.build('What is this?'), isNull);
      expect(b.build('?!'), isNull);
      expect(b.build(''), isNull);
    });
    test('synonyms are added', () {
      final q = b.build('my pressure')!;
      expect(q, contains('"bp"'));
      expect(q, contains('"রক্তচাপ"*'));
    });
    test('Bangla words with a suffix find their group', () {
      final q = b.build('আমার প্রেশারের ওষুধ কী?')!;
      expect(q, contains('"blood pressure"'));
      expect(q, contains('"tablet"'));
      expect(q, isNot(contains('"কী"')));
    });
    test('a multi-word synonym is found in the question', () {
      expect(b.build('blood pressure notes')!, contains('"bp"'));
    });
    test('quotes and search syntax are made harmless', () {
      final q = b.build('sugar" OR NEAR(x) -* ^')!;
      expect(q, isNot(contains('NEAR(')));
      expect('"'.allMatches(q).length.isEven, isTrue);
    });
    test('numbers are kept, single letters are not', () {
      expect(b.keywords('x 5 130'), ['5', '130']);
    });
    test(
      'words of three or more letters match as a prefix, short ones do not',
      () {
        final q = b.build('napa 5')!;
        expect(q, contains('"napa"*'));
        expect(q, contains('"5" '.trim()));
        expect(q, isNot(contains('"5"*')));
      },
    );
    test('a two-letter word is kept, and searched whole, not as a prefix', () {
      expect(b.keywords('bp'), ['bp']);
      final q = b.build('bp')!;
      expect(q, contains('"bp" '));
      expect(q, isNot(contains('"bp"*')));
    });
    test('a multi-word synonym alone is enough to find its group', () {
      final lex = DocumentLexicon.parse(
        '{"stopwords": [], "groups": [["heart attack", "mi"]]}',
      );
      final builder = DocumentQueryBuilder(lex);
      // "heart" and "attack" are not members themselves; only the phrase is.
      expect(builder.build('heart attack')!, contains('"mi"'));
      expect(builder.build('heart only')!, isNot(contains('"mi"')));
    });
    test('the number of terms is limited', () {
      final many = List.generate(40, (i) => 'word$i').join(' ');
      expect(
        ' OR '.allMatches(b.build(many)!).length + 1,
        lessThanOrEqualTo(16),
      );
    });
    test('the same word twice is searched once', () {
      expect(b.keywords('napa napa NAPA'), ['napa']);
    });
  });
}
