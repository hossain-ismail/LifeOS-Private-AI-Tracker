import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/translations/app_string.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/app/translations/strings.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/currency.dart';

// The Bengali block except the taka sign (U+09F3): a currency symbol that
// English text may use.
final _bengaliLetter = RegExp(r'[ঀ-৲৴-৿]');
final _placeholder = RegExp(r'@\w+');

Set<String> _placeholders(String text) =>
    _placeholder.allMatches(text).map((m) => m.group(0)!).toSet();

void main() {
  test('example text names no currency', () {
    for (final s in [Strings.homeQuickHint, Strings.quickHint]) {
      expect('${s.en} ${s.bn}', isNot(matches(r'taka|টাকা|৳|\$')));
    }
  });

  group('every string', () {
    test('has English and Bengali text, and keys are unique', () {
      final keys = <String>{};
      for (final s in Strings.all) {
        expect(s.en.trim(), isNotEmpty, reason: '${s.key} English');
        expect(s.bn.trim(), isNotEmpty, reason: '${s.key} Bengali');
        expect(keys.add(s.key), isTrue, reason: 'duplicate key ${s.key}');
      }
    });

    test('is really translated: Bengali differs from English', () {
      for (final s in Strings.all) {
        expect(s.bn, isNot(s.en), reason: '${s.key} is not translated');
      }
    });

    test('Bengali text is written in Bengali, English text is not', () {
      for (final s in Strings.all) {
        expect(
          _bengaliLetter.hasMatch(s.bn),
          isTrue,
          reason: '${s.key}: Bengali text has no Bengali letters',
        );
        expect(
          _bengaliLetter.hasMatch(s.en),
          isFalse,
          reason: '${s.key}: English text contains Bengali letters',
        );
      }
    });

    test('uses the same @placeholders in both languages', () {
      for (final s in Strings.all) {
        expect(
          _placeholders(s.bn),
          _placeholders(s.en),
          reason: '${s.key}: placeholders differ',
        );
      }
    });
  });

  test('nothing declared in strings.dart is missing from Strings.all', () {
    final source = File('lib/app/translations/strings.dart').readAsStringSync();
    final declared = RegExp(r'AppString\(').allMatches(source).length;
    expect(
      Strings.all.length,
      declared,
      reason:
          'A string is declared but not added to Strings.all (or the reverse). '
          'It would show its key instead of text.',
    );
  });

  group('the app data that needs a name', () {
    test('every currency in the profile list has a name in both languages', () {
      for (final currency in Currencies.all) {
        final name = Strings.currencyName(currency);
        expect(name.key, 'currency.${currency.code}');
        expect(name.en, isNotEmpty);
        expect(name.bn, isNotEmpty);
      }
    });

    test('there are no names for currencies that are not offered', () {
      final offered = Currencies.all.map((c) => 'currency.${c.code}').toSet();
      expect(Strings.currencyNames.map((s) => s.key).toSet(), offered);
    });

    test('every module has a name and a description', () {
      for (final module in AppModule.values) {
        expect(Strings.moduleName(module).key, 'module.${module.id}');
        expect(
          Strings.moduleDescription(module).key,
          'module.${module.id}.desc',
        );
      }
    });
  });

  group('AppTranslations', () {
    final keys = AppTranslations().keys;

    test('registers exactly the app languages', () {
      expect(keys.keys.toSet(), {
        for (final language in AppLanguage.values) language.code,
      });
    });

    test('both languages have exactly the same keys', () {
      expect(keys['bn']!.keys.toSet(), keys['en']!.keys.toSet());
      expect(keys['en']!.keys.toSet(), Strings.all.map((s) => s.key).toSet());
    });

    test('carries the right text per language', () {
      expect(keys['en']![Strings.tabHome.key], 'Home');
      expect(keys['bn']![Strings.tabHome.key], 'হোম');
    });

    test('English is the fallback language', () {
      expect(AppTranslations.fallback.languageCode, 'en');
    });
  });

  test('AppString exposes its parts', () {
    const s = AppString('x.y', en: 'English', bn: 'বাংলা');
    expect(s.key, 'x.y');
    expect(s.en, 'English');
    expect(s.bn, 'বাংলা');
  });
}
