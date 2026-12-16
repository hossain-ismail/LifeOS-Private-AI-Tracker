import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/chat_language.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_data.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_replies.dart';
import 'package:lifeos/features/ai/guardrails/domain/output_checker.dart';

import 'guardrail_fixture.dart';

void main() {
  final data = loadGuardrailData();

  group('OutputChecker', () {
    final c = OutputChecker(data);
    List<OutputProblem> check(
      String reply,
      ChatLanguage lang, [
      Set<String> numbers = const {},
    ]) => c.check(reply: reply, language: lang, allowedNumbers: numbers);

    test('a clean reply has no problems', () {
      expect(
        check('You spent 1,250.50 on food.', ChatLanguage.english, {'1250.50'}),
        isEmpty,
      );
    });
    test('an empty reply is a problem', () {
      expect(check('  ', ChatLanguage.english), [OutputProblem.empty]);
    });
    test('a number the app did not compute is a problem', () {
      expect(check('You spent 900 on food.', ChatLanguage.english, {'800'}), [
        OutputProblem.unknownNumber,
      ]);
    });
    test('Bangla digits and commas match the allowed figures', () {
      expect(
        check('আপনার খরচ ১,২৫০ টাকা', ChatLanguage.bangla, {'1250'}),
        isEmpty,
      );
    });
    test('wrong script is a problem', () {
      expect(check('You spent 800.', ChatLanguage.bangla, {'800'}), [
        OutputProblem.wrongLanguage,
      ]);
      expect(check('আপনার খরচ ৮০০ টাকা', ChatLanguage.english, {'800'}), [
        OutputProblem.wrongLanguage,
      ]);
    });
    test(
      'Banglish chats expect Bangla script; other scripts are not checked',
      () {
        expect(
          check('আপনার খরচ ৮০০ টাকা', ChatLanguage.banglish, {'800'}),
          isEmpty,
        );
        expect(check('anything', ChatLanguage.other), isEmpty);
      },
    );
    test('equal Bangla and Latin letters are accepted for both languages', () {
      expect(check('ক a', ChatLanguage.bangla), isEmpty);
      expect(check('ক a', ChatLanguage.english), isEmpty);
    });
    test(
      'an unknown language is not script-checked, even with Bangla text',
      () {
        expect(check('আপনার খরচ', ChatLanguage.other), isEmpty);
      },
    );
    test('a rude word in the reply is a problem', () {
      expect(check('This is shit.', ChatLanguage.english), [
        OutputProblem.containsSlang,
      ]);
    });
    test('more than three sentences is too long; decimals do not split', () {
      expect(check('One. Two. Three. Four.', ChatLanguage.english), [
        OutputProblem.tooLong,
      ]);
      expect(check('One. Two. Three.', ChatLanguage.english, {}), isEmpty);
      expect(
        check('Average 7.2 hours. Good.', ChatLanguage.english, {'7.2'}),
        isEmpty,
      );
      expect(check('এক। দুই। তিন। চার।', ChatLanguage.bangla), [
        OutputProblem.tooLong,
      ]);
    });
    test('several problems are all reported', () {
      expect(
        check('Shit 5. A. B. C.', ChatLanguage.bangla),
        containsAll([
          OutputProblem.wrongLanguage,
          OutputProblem.containsSlang,
          OutputProblem.unknownNumber,
          OutputProblem.tooLong,
        ]),
      );
    });
  });

  group('asset files', () {
    test('every required file exists and is listed for the app', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('assets/guardrails/'));
      expect(pubspec, contains('assets/i18n/'));
      for (final name in GuardrailData.requiredFiles) {
        final folder = name.startsWith('replies_')
            ? 'assets/i18n'
            : 'assets/guardrails';
        expect(File('$folder/$name').existsSync(), isTrue, reason: name);
      }
    });

    test('a missing file is reported by name', () {
      expect(
        () => GuardrailData.parse({}),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('banglish_words.txt'),
          ),
        ),
      );
    });

    test('lists ignore blank lines and # comments', () {
      expect(data.banglishWords, isNot(contains('')));
      expect(data.banglishWords.any((w) => w.startsWith('#')), isFalse);
      expect(data.banglishWords, contains('taka'));
    });

    test('blank lines and # comments in a word file are ignored', () {
      final files = <String, String>{};
      for (final name in GuardrailData.requiredFiles) {
        final folder = name.startsWith('replies_')
            ? 'assets/i18n'
            : 'assets/guardrails';
        files[name] = File('$folder/$name').readAsStringSync();
      }
      files['banglish_words.txt'] = '\n\n# note\n   \ntaka\n\n';
      final parsed = GuardrailData.parse(files);
      expect(parsed.banglishWords, ['taka']);
    });

    test('a missing reply falls back to English, then to the key', () {
      const replies = GuardrailReplies(
        bangla: {'a': 'বাংলা'},
        english: {'a': 'english', 'b': 'only english'},
      );
      expect(replies.text('a', ChatLanguage.bangla), 'বাংলা');
      expect(replies.text('b', ChatLanguage.bangla), 'only english');
      expect(replies.text('zzz', ChatLanguage.bangla), 'zzz');
      expect(replies.text('zzz', ChatLanguage.english), 'zzz');
    });

    test('both reply files have the same keys, and the number placeholder', () {
      final bn = data.replies.bangla.keys.toSet();
      final en = data.replies.english.keys.toSet();
      expect(bn, en);
      for (final key in ['emergency', 'crisis']) {
        expect(data.replies.bangla[key], contains('{number}'));
        expect(data.replies.english[key], contains('{number}'));
      }
    });

    test('every greeting has an English and a Bangla reply and a pattern', () {
      expect(data.greetings.length, greaterThanOrEqualTo(15));
      for (final g in data.greetings) {
        expect(g.patterns, isNotEmpty, reason: g.id);
        expect(g.replies[ChatLanguage.english], isNotEmpty, reason: g.id);
        expect(g.replies[ChatLanguage.bangla], isNotEmpty, reason: g.id);
      }
      expect(
        {for (final g in data.greetings) g.id}.length,
        data.greetings.length,
      );
    });

    test('no greeting pattern is also a rude word or an allow-list word', () {
      final rude = data.blocklist.toSet();
      for (final g in data.greetings) {
        for (final p in g.patterns) {
          expect(rude, isNot(contains(p.join(' '))), reason: g.id);
        }
      }
    });

    test('the allow-list and block-list share no word', () {
      expect(
        data.allowlist.toSet().intersection(data.blocklist.toSet()),
        isEmpty,
      );
    });

    test('the emergency number is digits and the lists are not empty', () {
      expect(RegExp(r'^\d{3,}$').hasMatch(data.emergencyNumber), isTrue);
      for (final l in [
        data.emergency,
        data.crisis,
        data.advice,
        data.financeAdvice,
        data.scopeKeywords,
        data.offTopicHints,
      ]) {
        expect(l, isNotEmpty);
      }
    });

    test('no reply text names a profession or a currency symbol', () {
      final all = [
        ...data.replies.english.values,
        ...data.replies.bangla.values,
      ].join(' ');
      for (final bad in ['Kotlin', 'coding', 'programmer', '৳', '\$', '€']) {
        expect(all, isNot(contains(bad)), reason: bad);
      }
    });

    test(
      'scope.json and safety.json are valid JSON with the expected keys',
      () {
        final scope = jsonDecode(
          File('assets/guardrails/scope.json').readAsStringSync(),
        ) as Map;
        expect(
          scope.keys,
          containsAll(['keywords', 'weak_keywords', 'off_topic_hints']),
        );
        final safety = jsonDecode(
          File('assets/guardrails/safety.json').readAsStringSync(),
        ) as Map;
        expect(
          safety.keys,
          containsAll([
            'emergency_number',
            'emergency',
            'crisis',
            'advice',
            'finance_advice',
            'take_question',
          ]),
        );
      },
    );
  });
}
