import 'dart:convert';

/// The words a search ignores, and the groups of words that mean the same
/// thing ("pressure", "BP", "রক্তচাপ").
class DocumentLexicon {
  const DocumentLexicon({required this.stopwords, required this.groups});

  factory DocumentLexicon.parse(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    return DocumentLexicon(
      stopwords: {
        for (final w in (data['stopwords'] as List)) _lower(w as String),
      },
      groups: [
        for (final g in (data['groups'] as List))
          [for (final w in (g as List)) _lower(w as String)],
      ],
    );
  }

  final Set<String> stopwords;
  final List<List<String>> groups;
}

String _lower(String s) => s.toLowerCase().trim();

/// Turns a question into an FTS5 search expression.
///
/// Filler words are dropped, every remaining word is searched together with
/// its synonyms, and any one of them may match (the best passages are ranked
/// first by BM25). All text is quoted, so what the user typed can never be
/// read as search syntax.
class DocumentQueryBuilder {
  const DocumentQueryBuilder(this.lexicon, {this.maxTerms = 16});

  final DocumentLexicon lexicon;
  final int maxTerms;

  // Letters, digits, and the Bangla vowel signs that belong inside a word.
  static final _wordPart = RegExp(r'[\p{L}\p{N}ঁ-ঃ়া-্ৗ]+', unicode: true);

  /// The words of [text] that are worth searching for, lower-cased.
  List<String> keywords(String text) {
    final out = <String>[];
    for (final m in _wordPart.allMatches(text.toLowerCase())) {
      final w = m[0]!;
      if (lexicon.stopwords.contains(w)) continue;
      final isNumber = RegExp(r'^[\p{N}]+$', unicode: true).hasMatch(w);
      if (w.length < 2 && !isNumber) continue;
      if (!out.contains(w)) out.add(w);
    }
    return out;
  }

  /// An FTS5 MATCH expression for [question], or null when nothing in it is
  /// worth searching for.
  String? build(String question) {
    final words = keywords(question);
    if (words.isEmpty) return null;
    final whole = question.toLowerCase();
    final terms = <String>[];

    void add(String term) {
      if (!terms.contains(term) && terms.length < maxTerms) terms.add(term);
    }

    for (final w in words) {
      add(w);
    }
    for (final group in lexicon.groups) {
      final hit = group.any((member) {
        if (member.contains(' ')) return whole.contains(member);
        return words.any(
          (w) => w == member || (member.length >= 3 && w.startsWith(member)),
        );
      });
      if (hit) group.forEach(add);
    }
    return terms.map(_quote).join(' OR ');
  }

  /// "term" (a prefix search for words of three or more letters, so
  /// "প্রেশারের" is found by "প্রেশার"). Quotes inside are doubled.
  String _quote(String term) {
    final safe = term.replaceAll('"', '""');
    final prefix = !term.contains(' ') && term.length >= 3 ? '*' : '';
    return '"$safe"$prefix';
  }
}
