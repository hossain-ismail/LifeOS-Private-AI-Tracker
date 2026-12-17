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
    Iterable<String> financeAdvice = const [],
    Iterable<String> medicineWords = const [],
    Iterable<String> takeVerbs = const [],
    Iterable<String> statusWords = const [],
    Iterable<String> nonMedicineTake = const [],
  }) : _emergency = _phrases(emergency),
       _crisis = _phrases(crisis),
       _advice = _phrases(advice),
       _financeAdvice = _phrases(financeAdvice),
       _medicineWords = _phrases(medicineWords),
       _takeVerbs = _phrases(takeVerbs),
       _statusWords = _phrases(statusWords),
       _nonMedicineTake = _phrases(nonMedicineTake);

  final List<List<String>> _emergency;
  final List<List<String>> _crisis;
  final List<List<String>> _advice;
  final List<List<String>> _financeAdvice;
  final List<List<String>> _medicineWords;
  final List<List<String>> _takeVerbs;
  final List<List<String>> _statusWords;
  final List<List<String>> _nonMedicineTake;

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
  bool asksForAdvice(String text) {
    final words = _words(text);
    // "can I take time from work for study" is not about medicine. Only the
    // short "... take" phrases are skipped; doses and diagnoses stay blocked.
    final notMedicine = PhraseMatcher.containsAny(words, _nonMedicineTake);
    for (final phrase in _advice) {
      if (notMedicine && phrase.isNotEmpty && phrase.last == 'take') continue;
      if (PhraseMatcher.containsAny(words, [phrase])) return true;
    }
    // "2 Napa khabo?" -- a question about taking a medicine. "Which medicines
    // are still left to take?" checks the records, so it is not advice.
    return (text.contains('?') || text.contains('\uFF1F')) &&
        PhraseMatcher.containsAny(words, _medicineWords) &&
        PhraseMatcher.containsAny(words, _takeVerbs) &&
        !PhraseMatcher.containsAny(words, _statusWords);
  }

  /// A question about investing (shares, crypto, lottery). We only track money.
  bool asksForFinanceAdvice(String text) =>
      PhraseMatcher.containsAny(_words(text), _financeAdvice);

  static List<String> _words(String text) => TextNormalizer.words(
    TextNormalizer.lower(TextNormalizer.normalize(text)),
  );
}
