import 'phrase_matcher.dart';
import 'text_normalizer.dart';

/// Finds rude words in a message.
///
/// It matches whole words only, so harmless words that merely contain a rude
/// part are never blocked (the "Scunthorpe problem"). Words on the medical
/// allow-list are never blocked. It also sees through simple disguises:
/// look-alike symbols (f@ck), spaced or dotted letters (f.u.c.k) and
/// stretched letters (fuuuck).
class SlangFilter {
  SlangFilter({
    required Iterable<String> blocklist,
    required Iterable<String> allowlist,
  }) : _allow = {for (final w in allowlist) TextNormalizer.lower(_clean(w))} {
    for (final raw in blocklist) {
      final entry = TextNormalizer.lower(_clean(raw));
      if (entry.isEmpty) continue;
      final parts = PhraseMatcher.parse(entry);
      if (parts.length > 1) {
        _phrases.add(parts);
      } else if (parts.length == 1) {
        _words.add(parts.first);
      }
    }
  }

  final Set<String> _allow;
  final Set<String> _words = {};
  final List<List<String>> _phrases = [];

  static String _clean(String s) => TextNormalizer.normalize(s);

  bool containsSlang(String text) {
    final lowered = TextNormalizer.lower(_clean(text));
    // The second copy turns look-alike symbols inside words into letters.
    for (final copy in {lowered, _mapSymbols(lowered)}) {
      final words = TextNormalizer.words(copy);
      if (PhraseMatcher.containsAny(words, _phrases)) return true;
      for (final w in words) {
        if (_allow.contains(w)) continue;
        if (_wordIsRude(w)) return true;
      }
      for (final joined in _joinedLetterRuns(words)) {
        if (_wordIsRude(joined)) return true;
      }
    }
    return false;
  }

  bool _wordIsRude(String w) {
    final hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(w);
    final candidates = <String>{w};
    if (hasLetter) candidates.add(_unleet(w));
    for (final c in candidates) {
      if (_words.contains(c)) return true;
      // Stretched letters ("fuuuuck") only count when a letter repeats 3+ times.
      if (_stretched.hasMatch(c)) {
        if (_words.contains(c.replaceAllMapped(_stretched, (m) => m[1]!)) ||
            _words.contains(
              c.replaceAllMapped(_stretched, (m) => '${m[1]}${m[1]}'),
            )) {
          return true;
        }
      }
    }
    return false;
  }

  /// "f u c k" and "f.u.c.k" arrive as single-letter words; join each run of
  /// three or more.
  static Iterable<String> _joinedLetterRuns(List<String> words) sync* {
    final run = StringBuffer();
    var count = 0;
    for (final w in [...words, '']) {
      if (w.length == 1 && RegExp('[a-z]').hasMatch(w)) {
        run.write(w);
        count++;
      } else {
        if (count >= 3) yield run.toString();
        run.clear();
        count = 0;
      }
    }
  }

  static const Map<String, String> _leet = {
    '@': 'a',
    '0': 'o',
    '\$': 's',
    '1': 'i',
    '3': 'e',
    '5': 's',
    '!': 'i',
  };

  static String _unleet(String w) {
    final b = StringBuffer();
    for (final ch in w.split('')) {
      b.write(_leet[ch] ?? ch);
    }
    return b.toString();
  }

  static final RegExp _stretched = RegExp(r'(\p{L})\1{2,}', unicode: true);

  static final RegExp _insideWord = RegExp(
    r'(?<=\p{L})[@$!]+(?=\p{L})',
    unicode: true,
  );

  static String _mapSymbols(String text) => text.replaceAllMapped(
    _insideWord,
    (m) => m[0]!.split('').map((c) => _leet[c] ?? c).join(),
  );
}
