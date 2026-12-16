import 'chat_language.dart';
import 'guardrail_data.dart';
import 'slang_filter.dart';
import 'text_normalizer.dart';

enum OutputProblem {
  empty,
  wrongLanguage,
  containsSlang,
  unknownNumber,
  tooLong,
}

/// Checks an AI-written reply before the user sees it.
///
/// If any problem is found the app shows a fixed template reply instead.
class OutputChecker {
  OutputChecker(GuardrailData data, {this.maxSentences = 3})
    : _slang = SlangFilter(
        blocklist: data.blocklist,
        allowlist: data.allowlist,
      );

  final SlangFilter _slang;
  final int maxSentences;

  static final RegExp _number = RegExp(r'\d+(?:[.,]\d+)*');
  static final RegExp _sentenceEnd = RegExp(r'[.!?।](?:\s|$)');

  /// [allowedNumbers] are the figures the app computed (for example "1250.50"
  /// or "1,250"); the reply may not contain any other figure.
  List<OutputProblem> check({
    required String reply,
    required ChatLanguage language,
    required Set<String> allowedNumbers,
  }) {
    final text = TextNormalizer.normalize(reply);
    if (text.isEmpty) return [OutputProblem.empty];
    final problems = <OutputProblem>[];

    if (!_languageMatches(text, language)) {
      problems.add(OutputProblem.wrongLanguage);
    }
    if (_slang.containsSlang(text)) problems.add(OutputProblem.containsSlang);

    final allowed = {for (final n in allowedNumbers) _canonical(n)};
    for (final m in _number.allMatches(text)) {
      if (!allowed.contains(_canonical(m[0]!))) {
        problems.add(OutputProblem.unknownNumber);
        break;
      }
    }

    final sentences = text
        .split(_sentenceEnd)
        .where((s) => s.trim().isNotEmpty)
        .length;
    if (sentences > maxSentences) problems.add(OutputProblem.tooLong);
    return problems;
  }

  static String _canonical(String n) =>
      TextNormalizer.normalize(n).replaceAll(',', '');

  /// Bangla and Banglish chats get Bangla-script replies, English gets Latin.
  static bool _languageMatches(String text, ChatLanguage language) {
    if (language == ChatLanguage.other) return true;
    var bangla = 0;
    var latin = 0;
    for (final r in text.runes) {
      if (r >= 0x0980 && r <= 0x09DF) bangla++;
      if ((r >= 0x61 && r <= 0x7A) || (r >= 0x41 && r <= 0x5A)) latin++;
    }
    final wantsBangla =
        language == ChatLanguage.bangla || language == ChatLanguage.banglish;
    return wantsBangla ? bangla >= latin : latin >= bangla;
  }
}
