import 'dart:convert';

import '../../guardrails/domain/phrase_matcher.dart';

/// The words the Quick Add rules look for (from `assets/quickadd/lexicon.json`).
class QuickLexicon {
  QuickLexicon._(this._lists, this.accounts, this.categories);

  final Map<String, List<List<String>>> _lists;

  /// canonical account key -> word forms ("bkash" -> bkash, bikash, বিকাশ)
  final Map<String, List<String>> accounts;

  /// kind ("expense"/"income"/"time") -> category name -> phrases
  final Map<String, Map<String, List<List<String>>>> categories;

  List<List<String>> list(String name) => _lists[name] ?? const [];

  factory QuickLexicon.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final lists = <String, List<List<String>>>{};
    final plain = [
      'currency',
      'hour_units',
      'minute_units',
      'distance_units',
      'weight_units',
      'yesterday',
      'today',
      'day_before',
      'sleep',
      'bp',
      'glucose',
      'fasting',
      'after_meal',
      'weight',
      'exercise',
      'take',
      'medicine_names',
      'income',
      'expense_verbs',
      'transfer',
      'choice_words',
      'skip_words',
      'pulse',
    ];
    // Lists that may be absent from an older lexicon file.
    const optional = [
      'range_cues',
      'day_words',
      'each_words',
      'filler_words',
      'quantity_units',
      'buy_words',
    ];
    for (final k in optional) {
      final raw = json[k];
      lists[k] = raw is List
          ? [for (final p in raw) PhraseMatcher.parse(p as String)]
          : const [];
    }
    for (final k in plain) {
      final raw = json[k];
      if (raw is! List) throw FormatException('lexicon is missing "$k"');
      lists[k] = [for (final p in raw) PhraseMatcher.parse(p as String)];
    }
    final accounts = <String, List<String>>{};
    (json['accounts'] as Map<String, dynamic>).forEach((key, v) {
      accounts[key] = [
        for (final a in (v as List)) PhraseMatcher.parse(a as String).join(' '),
      ];
    });
    final cats = <String, Map<String, List<List<String>>>>{};
    (json['categories'] as Map<String, dynamic>).forEach((kind, byName) {
      cats[kind] = {
        for (final e in (byName as Map<String, dynamic>).entries)
          e.key: [
            for (final p in (e.value as List)) PhraseMatcher.parse(p as String),
          ],
      };
    });
    return QuickLexicon._(lists, accounts, cats);
  }
}
