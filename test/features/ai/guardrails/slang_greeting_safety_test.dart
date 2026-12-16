import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/chat_language.dart';
import 'package:lifeos/features/ai/guardrails/domain/greeting_responder.dart';
import 'package:lifeos/features/ai/guardrails/domain/health_safety.dart';
import 'package:lifeos/features/ai/guardrails/domain/scope_checker.dart';
import 'package:lifeos/features/ai/guardrails/domain/slang_filter.dart';

import 'guardrail_fixture.dart';

void main() {
  final data = loadGuardrailData();

  group('SlangFilter', () {
    final filter = SlangFilter(
      blocklist: ['badword', 'two words', 'maggi2'],
      allowlist: ['badword2'],
    );
    test('matches whole words only', () {
      expect(filter.containsSlang('you badword'), isTrue);
      expect(filter.containsSlang('badwords'), isFalse);
      expect(filter.containsSlang('xbadword'), isFalse);
    });
    test('is case blind and ignores punctuation', () {
      expect(filter.containsSlang('BADWORD!!!'), isTrue);
      expect(filter.containsSlang('...badword,'), isTrue);
    });
    test('matches phrases of several words', () {
      expect(filter.containsSlang('so two words here'), isTrue);
      expect(filter.containsSlang('two other words'), isFalse);
    });
    test('sees through symbols, spaces, dots and stretched letters', () {
      final f = SlangFilter(
        blocklist: ['shit', 'bitch', 'fuck', 'asshole'],
        allowlist: [],
      );
      expect(f.containsSlang('sh!t'), isTrue);
      expect(f.containsSlang('b1tch'), isTrue);
      expect(f.containsSlang('a\$\$hole'), isTrue);
      expect(f.containsSlang('f u c k'), isTrue);
      expect(f.containsSlang('f.u.c.k'), isTrue);
      expect(f.containsSlang('fuuuuck'), isTrue);
      expect(f.containsSlang('shiiit'), isTrue);
    });
    test('two letters in a row are not "stretched"', () {
      final f = SlangFilter(blocklist: ['magi'], allowlist: []);
      expect(f.containsSlang('maggi noodles'), isFalse);
      expect(f.containsSlang('magi'), isTrue);
    });
    test('a number is never turned into letters', () {
      final f = SlangFilter(blocklist: ['io', 'is'], allowlist: []);
      expect(f.containsSlang('10 15'), isFalse);
      expect(f.containsSlang('i0'), isTrue);
    });
    test('two single letters are not joined, three are', () {
      final f = SlangFilter(blocklist: ['ab', 'abc'], allowlist: []);
      expect(f.containsSlang('a b'), isFalse);
      expect(f.containsSlang('a b c'), isTrue);
    });
    test('allow-list words are never blocked', () {
      final f = SlangFilter(blocklist: ['anal'], allowlist: ['anal']);
      expect(f.containsSlang('anal fissure'), isFalse);
    });
    test('the shipped lists block rude words in all three scripts', () {
      final real = SlangFilter(
        blocklist: data.blocklist,
        allowlist: data.allowlist,
      );
      for (final t in ['fuck', 'খানকি', 'harami', 'শুয়োরের বাচ্চা']) {
        expect(real.containsSlang(t), isTrue, reason: t);
      }
      expect(real.containsSlang('breast cancer test 500 taka'), isFalse);
    });
  });

  group('GreetingResponder', () {
    final r = GreetingResponder(data.greetings);

    test('answers a greeting in kind', () {
      expect(
        r.match('Assalamu Alaikum', ChatLanguage.english)!.reply,
        'Wa Alaikumus Salam',
      );
      expect(
        r.match('আসসালামু আলাইকুম', ChatLanguage.bangla)!.reply,
        'ওয়ালাইকুম আসসালাম',
      );
      expect(r.match('Namaskar', ChatLanguage.english)!.reply, 'Namaskar 🙏');
      expect(r.match('আদাব', ChatLanguage.bangla)!.reply, 'আদাব');
      expect(
        r.match('Merry Christmas', ChatLanguage.english)!.reply,
        'Merry Christmas!',
      );
      expect(
        r.match('Good morning', ChatLanguage.english)!.reply,
        'Good morning!',
      );
    });
    test('Banglish gets the Bangla reply', () {
      expect(
        r.match('kemon acho', ChatLanguage.banglish)!.reply,
        'ভালো আছি, ধন্যবাদ! আপনি কেমন আছেন?',
      );
    });
    test('an unknown script falls back to English', () {
      expect(r.match('hello', ChatLanguage.other)!.reply, 'Hello! 👋');
    });
    test('a pure greeting has nothing left over', () {
      final m = r.match('Hello!!', ChatLanguage.english)!;
      expect(m.isPure, isTrue);
      expect(m.rest, '');
    });
    test('keeps the rest of the message exactly (case, numbers)', () {
      final m = r.match(
        'Salam, Rich Dad Poor Dad 1 hour 7.2',
        ChatLanguage.english,
      )!;
      expect(m.isPure, isFalse);
      expect(m.rest, 'Rich Dad Poor Dad 1 hour 7.2');
    });
    test('answers several greetings in a row', () {
      final m = r.match('salam kemon acho', ChatLanguage.banglish)!;
      expect(m.ids, ['salam', 'how_are_you']);
      expect(m.reply, 'ওয়ালাইকুম আসসালাম ভালো আছি, ধন্যবাদ! আপনি কেমন আছেন?');
    });
    test('prefers the longest greeting', () {
      expect(r.match('good morning', ChatLanguage.english)!.ids, [
        'good_morning',
      ]);
    });
    test('a greeting must start the message', () {
      expect(r.match('lunch hello 200', ChatLanguage.english), isNull);
    });
    test('only whole words count', () {
      expect(r.match('hindi book', ChatLanguage.english), isNull);
      expect(r.match('high bp', ChatLanguage.english), isNull);
    });
    test('no greeting means null', () {
      expect(r.match('', ChatLanguage.english), isNull);
      expect(r.match('lunch 200 taka', ChatLanguage.english), isNull);
    });
  });

  group('HealthSafety', () {
    final s = HealthSafety(
      emergency: data.emergency,
      crisis: data.crisis,
      advice: data.advice,
      financeAdvice: data.financeAdvice,
      medicineWords: data.medicineWords,
      takeVerbs: data.takeVerbs,
    );
    test('finds emergencies and crises', () {
      expect(s.urgent('I have chest pain'), SafetyKind.emergency);
      expect(s.urgent('want to die'), SafetyKind.crisis);
      expect(s.urgent('lunch 200 taka'), isNull);
    });
    test('a crisis outranks an emergency', () {
      expect(s.urgent('chest pain and I want to die'), SafetyKind.crisis);
    });
    test('advice needs a question about taking medicine', () {
      expect(s.asksForAdvice('2 Napa khabo?'), isTrue);
      expect(s.asksForAdvice('2 Napa khabo'), isFalse);
      expect(s.asksForAdvice('lunch khabo?'), isFalse);
      expect(s.asksForAdvice('Napa?'), isFalse);
      expect(s.asksForAdvice('should i take 2'), isTrue);
    });
    test('the full-width question mark counts too', () {
      expect(s.asksForAdvice('Napa khabo？'), isTrue);
    });
    test('investment questions are caught', () {
      expect(s.asksForFinanceAdvice('should I invest in crypto'), isTrue);
      expect(s.asksForFinanceAdvice('I share the rent'), isFalse);
    });
  });

  group('ScopeChecker', () {
    final c = ScopeChecker(
      keywords: ['taka', 'খরচ*'],
      weakKeywords: ['today'],
      offTopicHints: ['joke'],
    );
    test('a topic word is in scope', () {
      expect(c.isInScope('lunch taka'), isTrue);
      expect(c.isInScope('খরচের হিসাব'), isTrue);
    });
    test('an off-topic hint beats weak words and numbers', () {
      expect(c.isInScope('joke today'), isFalse);
      expect(c.isInScope('joke 5'), isFalse);
    });
    test('a topic word beats an off-topic hint', () {
      expect(c.isInScope('joke taka'), isTrue);
    });
    test('weak words and bare numbers count when nothing says otherwise', () {
      expect(c.isInScope('today'), isTrue);
      expect(c.isInScope('250'), isTrue);
      expect(c.isInScope('12abc'), isFalse);
    });
    test('nothing recognised is out of scope', () {
      expect(c.isInScope('what is the capital of france'), isFalse);
      expect(c.isInScope(''), isFalse);
    });
  });
}
