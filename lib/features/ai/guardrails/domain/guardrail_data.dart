import 'dart:convert';

import 'chat_language.dart';
import 'greeting_responder.dart';
import 'guardrail_replies.dart';
import 'phrase_matcher.dart';

/// All the guardrail word lists and texts, parsed from the asset files.
///
/// [files] maps a file name (for example `greetings.json`) to its text, so
/// the same code reads the real asset bundle in the app and plain files in
/// tests.
class GuardrailData {
  GuardrailData._({
    required this.banglishWords,
    required this.blocklist,
    required this.allowlist,
    required this.greetings,
    required this.emergency,
    required this.crisis,
    required this.advice,
    required this.financeAdvice,
    required this.medicineWords,
    required this.takeVerbs,
    this.statusWords = const [],
    this.nonMedicineTake = const [],
    required this.emergencyNumber,
    required this.scopeKeywords,
    required this.scopeWeakKeywords,
    required this.offTopicHints,
    required this.replies,
  });

  static const requiredFiles = [
    'banglish_words.txt',
    'blocklist_bn.txt',
    'blocklist_banglish.txt',
    'blocklist_en.txt',
    'allowlist_medical.txt',
    'greetings.json',
    'safety.json',
    'scope.json',
    'replies_bn.json',
    'replies_en.json',
  ];

  final List<String> banglishWords;
  final List<String> blocklist;
  final List<String> allowlist;
  final List<GreetingRule> greetings;
  final List<String> emergency;
  final List<String> crisis;
  final List<String> advice;
  final List<String> financeAdvice;
  final List<String> medicineWords;
  final List<String> takeVerbs;

  /// Words that make a "take" question a check on the records ("which are
  /// still left to take?"), not a request for advice.
  final List<String> statusWords;

  /// "take time", "take a break": taking, but not medicine.
  final List<String> nonMedicineTake;
  final String emergencyNumber;
  final List<String> scopeKeywords;
  final List<String> scopeWeakKeywords;
  final List<String> offTopicHints;
  final GuardrailReplies replies;

  factory GuardrailData.parse(Map<String, String> files) {
    for (final name in requiredFiles) {
      if (!files.containsKey(name)) {
        throw FormatException('Missing guardrail file $name');
      }
    }
    String file(String name) {
      final text = files[name];
      if (text == null) throw FormatException('Missing guardrail file $name');
      return text;
    }

    List<String> lines(String name) => [
      for (final line in const LineSplitter().convert(file(name)))
        if (line.trim().isNotEmpty && !line.trimLeft().startsWith('#'))
          line.trim(),
    ];

    Map<String, dynamic> json(String name) =>
        jsonDecode(file(name)) as Map<String, dynamic>;
    List<String> strings(Map<String, dynamic> m, String key) => [
      for (final v in (m[key] as List)) v as String,
    ];
    Map<String, String> table(String name) => {
      for (final e in json(name).entries) e.key: e.value as String,
    };

    final greetingJson = json('greetings.json');
    final greetings = [
      for (final g in (greetingJson['greetings'] as List))
        GreetingRule(
          id: (g as Map)['id'] as String,
          patterns: [
            for (final p in (g['patterns'] as List))
              PhraseMatcher.parse(p as String),
          ],
          replies: {
            ChatLanguage.english: (g['replies'] as Map)['english'] as String,
            ChatLanguage.bangla: (g['replies'] as Map)['bangla'] as String,
          },
        ),
    ];
    final safety = json('safety.json');
    final scope = json('scope.json');

    return GuardrailData._(
      banglishWords: lines('banglish_words.txt'),
      blocklist: [
        ...lines('blocklist_bn.txt'),
        ...lines('blocklist_banglish.txt'),
        ...lines('blocklist_en.txt'),
      ],
      allowlist: lines('allowlist_medical.txt'),
      greetings: greetings,
      emergency: strings(safety, 'emergency'),
      crisis: strings(safety, 'crisis'),
      advice: strings(safety, 'advice'),
      financeAdvice: strings(safety, 'finance_advice'),
      medicineWords: strings(
        safety['take_question'] as Map<String, dynamic>,
        'medicine_words',
      ),
      takeVerbs: strings(
        safety['take_question'] as Map<String, dynamic>,
        'take_verbs',
      ),
      statusWords: strings(
        safety['take_question'] as Map<String, dynamic>,
        'status_words',
      ),
      nonMedicineTake: strings(
        safety['take_question'] as Map<String, dynamic>,
        'non_medicine_take',
      ),
      emergencyNumber: safety['emergency_number'] as String,
      scopeKeywords: strings(scope, 'keywords'),
      scopeWeakKeywords: strings(scope, 'weak_keywords'),
      offTopicHints: strings(scope, 'off_topic_hints'),
      replies: GuardrailReplies(
        bangla: table('replies_bn.json'),
        english: table('replies_en.json'),
      ),
    );
  }
}
