import 'chat_language.dart';
import 'phrase_matcher.dart';
import 'text_normalizer.dart';

class GreetingRule {
  const GreetingRule({
    required this.id,
    required this.patterns,
    required this.replies,
  });

  final String id;

  /// Word phrases, already normalised and lower case.
  final List<List<String>> patterns;
  final Map<ChatLanguage, String> replies;
}

class GreetingMatch {
  const GreetingMatch({
    required this.reply,
    required this.rest,
    required this.ids,
  });

  /// The greeting answer, in kind and in the user's language.
  final String reply;

  /// What is left of the message after the greeting ('' for a pure greeting).
  final String rest;

  final List<String> ids;

  bool get isPure => rest.isEmpty;
}

/// Answers a greeting with the same kind of greeting, in the same language.
///
/// "Assalamu alaikum" is answered with "Wa Alaikumus Salam", "Namaskar" with
/// "Namaskar", "Eid Mubarak" with "Eid Mubarak". It never comments on
/// religion. Several greetings in a row ("salam, kemon acho") are all
/// answered. Whatever follows is returned so the app can carry on with it.
class GreetingResponder {
  GreetingResponder(this.rules);

  final List<GreetingRule> rules;

  /// [text] must already be normalised (case kept).
  GreetingMatch? match(String text, ChatLanguage language) {
    final lowered = TextNormalizer.lower(text);
    final tokens = TextNormalizer.tokens(lowered);
    final words = [for (final t in tokens) t.text];
    var index = 0;
    final used = <GreetingRule>[];
    while (index < words.length) {
      GreetingRule? best;
      var bestLength = 0;
      for (final rule in rules) {
        for (final p in rule.patterns) {
          final n = PhraseMatcher.matchAt(words, index, p);
          if (n > bestLength) {
            best = rule;
            bestLength = n;
          }
        }
      }
      if (best == null) break;
      used.add(best);
      index += bestLength;
    }
    if (used.isEmpty) return null;

    var rest = '';
    if (index < tokens.length) {
      // Same length in both copies (lower-casing keeps positions).
      final source = lowered.length == text.length ? text : lowered;
      rest = source.substring(tokens[index].start).trim();
    }
    final key = _replyKey(language);
    final reply = used.map((r) => r.replies[key] ?? r.replies.values.first);
    return GreetingMatch(
      reply: reply.join(' '),
      rest: rest,
      ids: [for (final r in used) r.id],
    );
  }

  static ChatLanguage _replyKey(ChatLanguage language) =>
      language == ChatLanguage.bangla || language == ChatLanguage.banglish
      ? ChatLanguage.bangla
      : ChatLanguage.english;
}
