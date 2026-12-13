import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';

void main() {
  group('AppLanguage', () {
    test('saved codes are stable', () {
      expect(AppLanguage.english.code, 'en');
      expect(AppLanguage.bengali.code, 'bn');
    });

    test('fromCode round-trips and rejects unknown codes', () {
      for (final language in AppLanguage.values) {
        expect(AppLanguage.fromCode(language.code), language);
      }
      expect(AppLanguage.fromCode('fr'), isNull);
    });

    test('a Bengali phone starts in Bengali, everything else in English', () {
      expect(AppLanguage.fromDeviceCode('bn'), AppLanguage.bengali);
      expect(AppLanguage.fromDeviceCode('en'), AppLanguage.english);
      expect(AppLanguage.fromDeviceCode('hi'), AppLanguage.english);
      expect(AppLanguage.fromDeviceCode(null), AppLanguage.english);
    });
  });

  group('AppModule', () {
    test('saved ids are stable and unique', () {
      expect(AppModule.values.map((m) => m.id), [
        'money',
        'time',
        'health',
        'medicines',
      ]);
    });

    test('fromId round-trips and rejects unknown ids', () {
      for (final module in AppModule.values) {
        expect(AppModule.fromId(module.id), module);
      }
      expect(AppModule.fromId('goals'), isNull);
    });

    test('a new user gets Money, Time and Health but not Medicines', () {
      expect(AppModule.defaults, {
        AppModule.money,
        AppModule.time,
        AppModule.health,
      });
      expect(AppModule.defaults, isNot(contains(AppModule.medicines)));
    });
  });
}
