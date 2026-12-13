import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

void main() {
  test('a new user starts with taka, Dhaka time and the main modules', () {
    final profile = UserProfile.defaults();
    expect(profile.name, isNull);
    expect(profile.currency, Currencies.bdt);
    expect(profile.timezoneId, 'Asia/Dhaka');
    expect(profile.language, AppLanguage.english);
    expect(profile.modules, AppModule.main);
    expect(profile.isEnabled(AppModule.medicines), isFalse);
  });

  test('the starting language comes from the phone', () {
    expect(
      UserProfile.defaults(language: AppLanguage.bengali).language,
      AppLanguage.bengali,
    );
  });

  test('copyWith changes only what is given and keeps the name', () {
    final base = UserProfile.defaults().withName('Rina');
    final changed = base.copyWith(currency: Currencies.byCode('USD'));
    expect(changed.currency.code, 'USD');
    expect(changed.name, 'Rina');
    expect(changed.timezoneId, base.timezoneId);
  });

  test('withName can set the name to null', () {
    final named = UserProfile.defaults().withName('Rina');
    expect(named.withName(null).name, isNull);
  });

  test('equal profiles are equal whatever the order of their modules', () {
    final a = UserProfile.defaults().copyWith(
      modules: {AppModule.money, AppModule.health},
    );
    final b = UserProfile.defaults().copyWith(
      modules: {AppModule.health, AppModule.money},
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });

  test('profiles that differ in any field are not equal', () {
    final base = UserProfile.defaults();
    expect(base == base.withName('x'), isFalse);
    expect(base == base.copyWith(timezoneId: 'Asia/Kolkata'), isFalse);
    expect(base == base.copyWith(language: AppLanguage.bengali), isFalse);
    expect(base == base.copyWith(modules: {AppModule.money}), isFalse);
  });

  group('formatGmtOffset', () {
    test('whole hours', () {
      expect(formatGmtOffset(const Duration(hours: 6)), 'GMT+6');
      expect(formatGmtOffset(const Duration(hours: -5)), 'GMT-5');
    });

    test('half and quarter hours', () {
      expect(
        formatGmtOffset(const Duration(hours: 5, minutes: 30)),
        'GMT+5:30',
      );
      expect(
        formatGmtOffset(const Duration(hours: 5, minutes: 45)),
        'GMT+5:45',
      );
      expect(
        formatGmtOffset(const Duration(hours: -3, minutes: -30)),
        'GMT-3:30',
      );
    });

    test('zero is plain GMT', () {
      expect(formatGmtOffset(Duration.zero), 'GMT');
    });
  });
}
