import 'chat_language.dart';
import 'greeting_responder.dart';
import 'guardrail_data.dart';
import 'guardrail_replies.dart';
import 'health_safety.dart';
import 'language_detector.dart';
import 'scope_checker.dart';
import 'slang_filter.dart';
import 'text_normalizer.dart';

/// Why the guardrails stopped a message before the AI model.
enum GuardrailKind {
  slang,
  greeting,
  emergency,
  crisis,
  advice,
  financeAdvice,
  offTopic,
}

/// The three topics the assistant helps with.
enum Topic { money, time, health }

/// Result of running a message through the guardrails.
sealed class GuardrailOutcome {
  const GuardrailOutcome(this.language);
  final ChatLanguage language;
}

/// The guardrails answered; the AI model is not needed.
class GuardrailStop extends GuardrailOutcome {
  const GuardrailStop({
    required ChatLanguage language,
    required this.kind,
    required this.reply,
    this.showTopics = false,
  }) : super(language);

  final GuardrailKind kind;
  final String reply;

  /// Show the three topic buttons under the reply.
  final bool showTopics;

  /// A rude message is never saved as written (only a count is kept).
  bool get hideOriginalText => kind == GuardrailKind.slang;
}

/// The message is fine; carry on with [text].
class GuardrailContinue extends GuardrailOutcome {
  const GuardrailContinue({
    required ChatLanguage language,
    required this.text,
    this.greetingReply,
  }) : super(language);

  /// The message to process (cleaned, any greeting removed).
  final String text;

  /// Show this before the real answer when the message began with a greeting.
  final String? greetingReply;
}

/// Runs every chat message through the safety rules before the AI model.
///
/// Order: clean the text, detect the language, emergencies, rude words,
/// greetings, medical-advice requests, topic check. Emergencies come before
/// rude words on purpose, so someone in trouble who swears still sees the
/// emergency help. No model is needed for any of it.
class GuardrailPipeline {
  GuardrailPipeline(GuardrailData data)
    : _replies = data.replies,
      _number = data.emergencyNumber,
      _detector = LanguageDetector(data.banglishWords),
      _slang = SlangFilter(
        blocklist: data.blocklist,
        allowlist: data.allowlist,
      ),
      _greetings = GreetingResponder(data.greetings),
      _safety = HealthSafety(
        emergency: data.emergency,
        crisis: data.crisis,
        advice: data.advice,
        financeAdvice: data.financeAdvice,
        medicineWords: data.medicineWords,
        takeVerbs: data.takeVerbs,
        statusWords: data.statusWords,
        nonMedicineTake: data.nonMedicineTake,
      ),
      _scope = ScopeChecker(
        keywords: data.scopeKeywords,
        weakKeywords: data.scopeWeakKeywords,
        offTopicHints: data.offTopicHints,
      );

  final GuardrailReplies _replies;
  final String _number;
  final LanguageDetector _detector;
  final SlangFilter _slang;
  final GreetingResponder _greetings;
  final HealthSafety _safety;
  final ScopeChecker _scope;

  /// [recent] holds the languages of the last messages, newest first.
  GuardrailOutcome run(String input, {List<ChatLanguage> recent = const []}) {
    final text = TextNormalizer.normalize(input);
    final language = _detector.detect(text, recent: recent);
    GuardrailStop stop(
      GuardrailKind kind,
      String key, {
      String prefix = '',
    }) => GuardrailStop(
      language: language,
      kind: kind,
      reply: prefix + _replies.text(key, language, values: {'number': _number}),
      showTopics: kind == GuardrailKind.offTopic,
    );

    final urgent = _safety.urgent(text);
    if (urgent == SafetyKind.crisis) {
      return stop(GuardrailKind.crisis, 'crisis');
    }
    if (urgent == SafetyKind.emergency) {
      return stop(GuardrailKind.emergency, 'emergency');
    }

    if (_slang.containsSlang(text)) return stop(GuardrailKind.slang, 'slang');

    final greeting = _greetings.match(text, language);
    var rest = text;
    var prefix = '';
    if (greeting != null) {
      if (greeting.isPure) {
        return GuardrailStop(
          language: language,
          kind: GuardrailKind.greeting,
          reply: '${greeting.reply}\n${_replies.text('help_line', language)}',
          showTopics: true,
        );
      }
      rest = greeting.rest;
      prefix = '${greeting.reply}\n';
    }

    if (_safety.asksForFinanceAdvice(rest)) {
      return stop(
        GuardrailKind.financeAdvice,
        'finance_advice',
        prefix: prefix,
      );
    }
    if (_safety.asksForAdvice(rest)) {
      return stop(GuardrailKind.advice, 'advice', prefix: prefix);
    }
    if (!_scope.isInScope(rest)) {
      return stop(GuardrailKind.offTopic, 'off_topic', prefix: prefix);
    }
    return GuardrailContinue(
      language: language,
      text: rest,
      greetingReply: greeting?.reply,
    );
  }

  /// The label and example question for a topic button.
  ({String label, String example}) topic(Topic topic, ChatLanguage language) {
    final name = topic.name;
    return (
      label: _replies.text('chip_$name', language),
      example: _replies.text('example_$name', language),
    );
  }
}
