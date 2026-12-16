import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/chat_language.dart';
import 'package:lifeos/features/ai/guardrails/domain/language_detector.dart';
import 'package:lifeos/features/ai/guardrails/domain/phrase_matcher.dart';
import 'package:lifeos/features/ai/guardrails/domain/text_normalizer.dart';

import 'guardrail_fixture.dart';

void main() {
  group('TextNormalizer', () {
    test('turns Bangla digits into 0-9', () {
      expect(TextNormalizer.normalize('৮০০ টাকা ০১৯'), '800 টাকা 019');
    });
    test('removes invisible characters and squeezes spaces', () {
      expect(TextNormalizer.normalize('a​b   c\n d '), 'ab c d');
    });
    test('drops apostrophes so can\'t and cant match', () {
      expect(TextNormalizer.normalize("can't ‘x’ don`t"), 'cant x dont');
    });
    test('writes one-piece Bangla letters as letter + nukta', () {
      expect(TextNormalizer.normalize('য়'), 'য়');
      expect(TextNormalizer.normalize('ড়'), 'ড়');
      expect(TextNormalizer.normalize('ঢ়'), 'ঢ়');
      // The two spellings of the same word now compare equal.
      expect(
        TextNormalizer.normalize('কয়টা'),
        TextNormalizer.normalize('কয়টা'),
      );
    });
    test('keeps case; lower() changes it', () {
      expect(TextNormalizer.normalize('Rich Dad'), 'Rich Dad');
      expect(TextNormalizer.lower('Rich Dad'), 'rich dad');
    });
    test('words() splits on punctuation and keeps Bangla marks', () {
      expect(TextNormalizer.words('ঘণ্টা, 7.2 f.u!'), [
        'ঘণ্টা',
        '7',
        '2',
        'f',
        'u',
      ]);
    });
    test('tokens() report where each word is', () {
      final t = TextNormalizer.tokens('hi, bye');
      expect([t[0].start, t[0].end, t[1].start, t[1].end], [0, 2, 4, 7]);
    });
  });

  group('PhraseMatcher', () {
    test('matches a phrase only as consecutive whole words', () {
      expect(
        PhraseMatcher.matchAt(['a', 'chest', 'pain'], 1, ['chest', 'pain']),
        2,
      );
      expect(
        PhraseMatcher.matchAt(['chest', 'x', 'pain'], 0, ['chest', 'pain']),
        0,
      );
      expect(PhraseMatcher.matchAt(['chests'], 0, ['chest']), 0);
    });
    test('a star matches any ending', () {
      expect(PhraseMatcher.matchAt(['খরচের'], 0, ['খরচ*']), 1);
      expect(PhraseMatcher.matchAt(['খর'], 0, ['খরচ*']), 0);
    });
    test('a star word matches only at the start of a word', () {
      expect(PhraseMatcher.matchAt(['আখরচ'], 0, ['খরচ*']), 0);
      expect(PhraseMatcher.matchAt(['খরচ'], 0, ['খরচ*']), 1);
    });
    test('phrase longer than the text never matches', () {
      expect(PhraseMatcher.matchAt(['a'], 0, ['a', 'b']), 0);
      expect(PhraseMatcher.matchAt(['a'], 0, []), 0);
    });
    test('parse lower-cases and keeps the star', () {
      expect(PhraseMatcher.parse('Chest  PAIN'), ['chest', 'pain']);
      expect(PhraseMatcher.parse('বুক*'), ['বুক*']);
      expect(PhraseMatcher.parse("Can't breathe"), ['cant', 'breathe']);
    });
    test('containsAny finds a phrase anywhere', () {
      expect(
        PhraseMatcher.containsAny(
          ['x', 'chest', 'pain'],
          [
            ['nope'],
            ['chest', 'pain'],
          ],
        ),
        isTrue,
      );
      expect(
        PhraseMatcher.containsAny(
          ['x'],
          [
            ['y'],
          ],
        ),
        isFalse,
      );
    });
  });

  group('LanguageDetector', () {
    final detector = LanguageDetector(loadGuardrailData().banglishWords);

    test('Bangla script is Bangla', () {
      expect(detector.detect('আজ বাজার ৫০০ টাকা'), ChatLanguage.bangla);
    });
    test('English words are English', () {
      expect(
        detector.detect('I spent 200 on lunch today'),
        ChatLanguage.english,
      );
    });
    test('Latin Bangla words are Banglish', () {
      expect(
        detector.detect('ajke bazar 850 taka nagad e'),
        ChatLanguage.banglish,
      );
      expect(detector.detect('kemon acho'), ChatLanguage.banglish);
    });
    test('one Banglish word among many English words stays English', () {
      expect(
        detector.detect('Paid electricity bill 1850 taka'),
        ChatLanguage.english,
      );
    });
    test('mixed text goes to the language with more words', () {
      expect(
        detector.detect('Meeting ছিল ১ ঘণ্টা, তারপর coding ৩ ঘণ্টা'),
        ChatLanguage.bangla,
      );
      expect(
        detector.detect('office theke ferar pothe cha 50 taka'),
        ChatLanguage.banglish,
      );
    });
    test(
      'one Banglish word out of two Latin words is Banglish (exact tie)',
      () {
        expect(detector.detect('taka lunch'), ChatLanguage.banglish);
      },
    );
    test('a Bangla message with one Hindi word stays Bangla', () {
      expect(detector.detect('আজ বাজার नमस्ते'), ChatLanguage.bangla);
    });
    test('only the last three messages count', () {
      expect(
        detector.detect(
          'ok',
          recent: [
            ChatLanguage.banglish,
            ChatLanguage.bangla,
            ChatLanguage.english,
            ChatLanguage.english,
          ],
        ),
        ChatLanguage.banglish,
      );
    });
    test('equal Bangla and Latin word counts go to Bangla', () {
      expect(detector.detect('bazar বাজার'), ChatLanguage.bangla);
    });
    test('Devanagari and Arabic script are "other"', () {
      expect(detector.detect('नमस्ते आप कैसे हैं'), ChatLanguage.other);
      expect(detector.detect('السلام عليكم'), ChatLanguage.other);
    });
    test('numbers only: take the recent language, else the fallback', () {
      expect(detector.detect('500'), ChatLanguage.english);
      expect(
        detector.detect('500', recent: [ChatLanguage.bangla]),
        ChatLanguage.bangla,
      );
      expect(
        detector.detect('500', fallback: ChatLanguage.bangla),
        ChatLanguage.bangla,
      );
    });
    test('one unclear English word keeps the conversation language', () {
      expect(
        detector.detect(
          'ok',
          recent: [ChatLanguage.bangla, ChatLanguage.bangla],
        ),
        ChatLanguage.bangla,
      );
      expect(detector.detect('ok'), ChatLanguage.english);
    });
    test(
      'recent language is the majority of the last three, newest wins ties',
      () {
        expect(
          detector.detect(
            'ok',
            recent: [
              ChatLanguage.banglish,
              ChatLanguage.bangla,
              ChatLanguage.bangla,
              ChatLanguage.english,
            ],
          ),
          ChatLanguage.bangla,
        );
        expect(
          detector.detect(
            'ok',
            recent: [ChatLanguage.banglish, ChatLanguage.bangla],
          ),
          ChatLanguage.banglish,
        );
      },
    );
    test('clear English does not follow old Bangla messages', () {
      expect(
        detector.detect(
          'How much did I spend on food',
          recent: [ChatLanguage.bangla],
        ),
        ChatLanguage.english,
      );
    });
    test('Banglish word list is case blind', () {
      expect(detector.detect('Ajke Bazar 850 TAKA'), ChatLanguage.banglish);
    });
  });
}
