import 'chat_language.dart';
import 'text_normalizer.dart';

/// Works out the language of a message without any model.
///
/// 1. Count words by script. Bangla script wins ties.
/// 2. Latin words are Banglish when enough of them are known Banglish words.
/// 3. A lone unclear word keeps the language of the last few messages.
class LanguageDetector {
  LanguageDetector(Iterable<String> banglishWords)
    : _banglish = {for (final w in banglishWords) w.toLowerCase()};

  final Set<String> _banglish;

  ChatLanguage detect(
    String text, {
    List<ChatLanguage> recent = const [],
    ChatLanguage fallback = ChatLanguage.english,
  }) {
    final words = TextNormalizer.words(TextNormalizer.lower(text));
    var bangla = 0;
    var latin = 0;
    var other = 0;
    var banglishHits = 0;
    for (final w in words) {
      switch (_scriptOf(w)) {
        case _Script.bangla:
          bangla++;
        case _Script.latin:
          latin++;
          if (_banglish.contains(w)) banglishHits++;
        case _Script.other:
          other++;
        case _Script.none:
          break;
      }
    }

    if (bangla == 0 && latin == 0 && other == 0) {
      return _fromRecent(recent) ?? fallback;
    }
    if (other > bangla && other > latin) return ChatLanguage.other;
    if (bangla > 0 && bangla >= latin) return ChatLanguage.bangla;
    if (banglishHits >= 2 || (banglishHits >= 1 && banglishHits * 2 >= latin)) {
      return ChatLanguage.banglish;
    }
    // One unclear Latin word: do not flip the language of the conversation.
    if (bangla == 0 && latin <= 1 && banglishHits == 0) {
      final kept = _fromRecent(recent);
      if (kept != null) return kept;
    }
    return bangla > 0 ? ChatLanguage.bangla : ChatLanguage.english;
  }

  /// The language most of the last three messages used (newest wins ties).
  ChatLanguage? _fromRecent(List<ChatLanguage> recent) {
    if (recent.isEmpty) return null;
    final last = recent.take(3).toList();
    final counts = <ChatLanguage, int>{};
    for (final l in last) {
      counts[l] = (counts[l] ?? 0) + 1;
    }
    var best = last.first;
    for (final l in last) {
      if (counts[l]! > counts[best]!) best = l;
    }
    return best;
  }

  static _Script _scriptOf(String word) {
    for (final r in word.runes) {
      if (r >= 0x0980 && r <= 0x09FF) {
        // Digits are not letters.
        if (r >= 0x09E6 && r <= 0x09EF) continue;
        return _Script.bangla;
      }
      if ((r >= 0x61 && r <= 0x7A) || (r >= 0x41 && r <= 0x5A)) {
        return _Script.latin;
      }
      if ((r >= 0x0900 && r <= 0x097F) ||
          (r >= 0x0600 && r <= 0x06FF) ||
          (r >= 0x0750 && r <= 0x077F)) {
        return _Script.other;
      }
    }
    return _Script.none;
  }
}

enum _Script { bangla, latin, other, none }
