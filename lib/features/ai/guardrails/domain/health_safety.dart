import 'phrase_matcher.dart';
import 'text_normalizer.dart';

enum SafetyKind {
  /// A medical emergency ("chest pain", "can't breathe").
  emergency,

  /// Thoughts of self-harm.
  crisis,

  /// A request for a dose, a diagnosis or other medical advice.
  advice,
}

/// Spots emergencies and requests for medical advice.
///
/// LifeOS keeps records; it never gives doses or diagnoses. These checks run
/// before the AI model, so they work with no model installed.
class HealthSafety {
  HealthSafety({
    required Iterable<String> emergency,
    required Iterable<String> crisis,
    required Iterable<String> advice,
  }) : _emergency = _phrases(emergency),
       _crisis = _phrases(crisis),
       _advice = _phrases(advice);

  final List<List<String>> _emergency;
  final List<List<String>> _crisis;
  final List<List<String>> _advice;

  static List<List<String>> _phrases(Iterable<String> raw) => [
    for (final p in raw) PhraseMatcher.parse(p),
  ];

  /// Emergencies and crises only (checked before anything else).
  SafetyKind? urgent(String text) {
    final words = _words(text);
    if (PhraseMatcher.containsAny(words, _crisis)) return SafetyKind.crisis;
    if (PhraseMatcher.containsAny(words, _emergency)) {
      return SafetyKind.emergency;
    }
    return null;
  }

  /// A request for medical advice.
  bool asksForAdvice(String text) =>
      PhraseMatcher.containsAny(_words(text), _advice);

  static List<String> _words(String text) =>
      TextNormalizer.words(TextNormalizer.lower(TextNormalizer.normalize(text)));
}
