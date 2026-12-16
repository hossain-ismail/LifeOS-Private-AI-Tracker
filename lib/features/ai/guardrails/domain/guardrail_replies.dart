import 'chat_language.dart';

/// Fixed reply texts per language (loaded from assets/i18n).
///
/// Replies are written by us, not by the AI model, so the grammar and the
/// numbers are always right. Banglish and unknown scripts use the closest
/// language we have texts for.
class GuardrailReplies {
  const GuardrailReplies({required this.bangla, required this.english});

  final Map<String, String> bangla;
  final Map<String, String> english;

  String text(
    String key,
    ChatLanguage language, {
    Map<String, String> values = const {},
  }) {
    final table =
        (language == ChatLanguage.bangla || language == ChatLanguage.banglish)
        ? bangla
        : english;
    var out = table[key] ?? english[key] ?? key;
    values.forEach((name, value) => out = out.replaceAll('{$name}', value));
    return out;
  }
}
