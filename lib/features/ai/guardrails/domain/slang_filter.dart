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
  }) : _allow = {
         for (final w in allowlist) TextNormalizer.lower(_clean(w)),
       } {
    for (final raw in blocklist) {
      final entry = TextNormalizer.lower(_clean(raw));
      if (entry.isEmpty) continue;
      final parts = PhraseMatcher.parse(entry);
      if (parts.length > 1) {
        _phrases.add(parts);
      } else if (parts.length == 1) {
        _words.add(parts.first);
        final squeezed = _collapse(parts.first);
        // A very short word squeezed to one letter per run would match
        // ordinary words, so only longer ones get the squeezed form.
        if (squeezed.length >= 4 && _isLatin(squeezed)) {
          _squeezedWords.add(squeezed);
        }
      }
    }
  }

  final Set<String> _allow;
  final Set<String> _words = {};
  final Set<String> _squeezedWords = {};
  final List<List<String>> _phrases = [];

  static String _clean(String s) => TextNormalizer.normalize(s);

  bool containsSlang(String text) {
    final words = TextNormalizer.words(TextNormalizer.lower(_clean(text)));
    if (PhraseMatcher.containsAny(words, _phrases)) return true;
    for (final w in words) {
      if (_allow.contains(w)) continue;
      if (_wordIsRude(w)) return true;
    }
    for (final joined in _joinedLetterRuns(words)) {
      if (_wordIsRude(joined)) return true;
    }
    return false;
  }

  bool _wordIsRude(String w) {
    final hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(w);
    final candidates = <String>{w};
    if (hasLetter) candidates.add(_unleet(w));
    for (final c in candidates) {
      if (_words.contains(c) || _words.contains(_limitRuns(c))) return true;
      if (_isLatin(c) && _squeezedWords.contains(_collapse(c))) return true;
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

  /// Runs of three or more of the same letter become two ("fuuuck" -> "fuuck").
  static String _limitRuns(String w) =>
      w.replaceAllMapped(RegExp(r'(.)\1{2,}'), (m) => '${m[1]}${m[1]}');

  /// Every run of the same letter becomes one letter ("fuuuck" -> "fuck").
  static String _collapse(String w) =>
      w.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);

  static bool _isLatin(String w) => RegExp(r'^[a-z]+$').hasMatch(w);
}
