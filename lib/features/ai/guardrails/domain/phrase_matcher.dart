import 'text_normalizer.dart';

/// Matches word phrases against a message's words.
///
/// A phrase is words separated by spaces. A word ending with `*` matches any
/// word that starts with it (for Bangla endings such as "খরচের").
class PhraseMatcher {
  const PhraseMatcher._();

  /// Turns "Chest pain" or "বুক*" into lower-case words, keeping a trailing `*`.
  static List<String> parse(String phrase) {
    final cleaned = TextNormalizer.lower(TextNormalizer.normalize(phrase));
    final out = <String>[];
    for (final part in cleaned.split(' ')) {
      final w = TextNormalizer.words(part).join();
      if (w.isEmpty) continue;
      out.add(part.endsWith('*') ? '$w*' : w);
    }
    return out;
  }

  static bool _wordMatches(String pattern, String word) {
    if (pattern.endsWith('*')) {
      return word.startsWith(pattern.substring(0, pattern.length - 1));
    }
    return pattern == word;
  }

  /// How many words the phrase uses when it starts at [index], else 0.
  static int matchAt(List<String> words, int index, List<String> phrase) {
    if (phrase.isEmpty || index + phrase.length > words.length) return 0;
    for (var i = 0; i < phrase.length; i++) {
      if (!_wordMatches(phrase[i], words[index + i])) return 0;
    }
    return phrase.length;
  }

  static bool containsAny(List<String> words, Iterable<List<String>> phrases) {
    for (var i = 0; i < words.length; i++) {
      for (final p in phrases) {
        if (matchAt(words, i, p) > 0) return true;
      }
    }
    return false;
  }
}
