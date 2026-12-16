import 'phrase_matcher.dart';
import 'text_normalizer.dart';

/// Decides whether a message is about money, time, health or the app.
///
/// This is the quick first layer. A message passes when it has a topic word.
/// Weak words ("today", "hours") and bare numbers count too, unless the
/// message also has an off-topic hint ("joke", "cricket"). Messages that pass
/// here can still be judged off-topic later by the AI model.
class ScopeChecker {
  ScopeChecker({
    required Iterable<String> keywords,
    required Iterable<String> weakKeywords,
    required Iterable<String> offTopicHints,
  }) : _strong = _phrases(keywords),
       _weak = _phrases(weakKeywords),
       _off = _phrases(offTopicHints);

  final List<List<String>> _strong;
  final List<List<String>> _weak;
  final List<List<String>> _off;

  static List<List<String>> _phrases(Iterable<String> raw) => [
    for (final p in raw) PhraseMatcher.parse(p),
  ];

  bool isInScope(String text) {
    final words = TextNormalizer.words(
      TextNormalizer.lower(TextNormalizer.normalize(text)),
    );
    if (PhraseMatcher.containsAny(words, _strong)) return true;
    if (PhraseMatcher.containsAny(words, _off)) return false;
    if (PhraseMatcher.containsAny(words, _weak)) return true;
    return words.any((w) => RegExp(r'^\d+$').hasMatch(w));
  }
}
