import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/profile_rules.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../fakes.dart';

void main() {
  final timezones = FakeTimezones();

  group('normalizeName', () {
    test('trims spaces', () {
      expect(ProfileRules.normalizeName('  Ismail  '), 'Ismail');
    });

    test('empty, spaces-only and null all mean "no name"', () {
      expect(ProfileRules.normalizeName(''), isNull);
      expect(ProfileRules.normalizeName('   \n\t '), isNull);
      expect(ProfileRules.normalizeName(null), isNull);
    });

    test('keeps Bengali text as typed', () {
      expect(ProfileRules.normalizeName(' ইসমাইল '), 'ইসমাইল');
    });
  });

  group('nameLength counts what the user sees', () {
    test('plain letters', () => expect(ProfileRules.nameLength('Ismail'), 6));

    test('a Bengali conjunct is one character, not several code points', () {
      const word = 'ক্ষ'; // 3 code points, 1 visible character
      expect(word.runes.length, 3);
      expect(ProfileRules.nameLength(word), 1);
    });

    test('null has length 0', () => expect(ProfileRules.nameLength(null), 0));
  });

  group('check', () {
    final valid = UserProfile.defaults();

    test('the defaults are valid', () {
      expect(ProfileRules.check(valid, timezones), isEmpty);
    });

    test('a name of exactly 50 characters is allowed, 51 is not', () {
      final fifty = valid.withName('a' * 50);
      final fiftyOne = valid.withName('a' * 51);
      expect(ProfileRules.check(fifty, timezones), isEmpty);
      expect(ProfileRules.check(fiftyOne, timezones), {
        ProfileProblem.nameTooLong,
      });
    });

    test('50 Bengali conjuncts are allowed (counted as 50, not 150)', () {
      final profile = valid.withName('ক্ষ' * 50);
      expect(ProfileRules.check(profile, timezones), isEmpty);
    });

    test('turning off every main module is rejected', () {
      final none = valid.copyWith(modules: {});
      expect(ProfileRules.check(none, timezones), {
        ProfileProblem.noMainModule,
      });
    });

    test('Medicines alone does not count as a main module', () {
      final onlyMedicines = valid.copyWith(modules: {AppModule.medicines});
      expect(ProfileRules.check(onlyMedicines, timezones), {
        ProfileProblem.noMainModule,
      });
    });

    test('one main module is enough', () {
      for (final module in AppModule.main) {
        final one = valid.copyWith(modules: {module});
        expect(ProfileRules.check(one, timezones), isEmpty, reason: '$module');
      }
    });

    test('an unknown timezone is rejected', () {
      final bad = valid.copyWith(timezoneId: 'Mars/Olympus');
      expect(ProfileRules.check(bad, timezones), {
        ProfileProblem.unknownTimezone,
      });
    });

    test('a fixed offset is not a timezone', () {
      final bad = valid.copyWith(timezoneId: '+06:00');
      expect(ProfileRules.check(bad, timezones), {
        ProfileProblem.unknownTimezone,
      });
    });

    test('several problems are all reported together', () {
      final bad = valid
          .withName('a' * 80)
          .copyWith(modules: {}, timezoneId: 'Nowhere/Land');
      expect(ProfileRules.check(bad, timezones), {
        ProfileProblem.nameTooLong,
        ProfileProblem.noMainModule,
        ProfileProblem.unknownTimezone,
      });
    });
  });
}
