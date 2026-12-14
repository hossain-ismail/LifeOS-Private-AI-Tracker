import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_controller.dart';

import '../fakes.dart';

/// A repository whose save can be held back, to test double taps.
class _SlowRepository extends FakeProfileRepository {
  final release = Completer<void>();

  @override
  Future<void> save(UserProfile profile) async {
    await release.future;
    await super.save(profile);
  }
}

class _FailingRepository extends FakeProfileRepository {
  bool shouldFail = true;

  @override
  Future<void> save(UserProfile profile) async {
    if (shouldFail) throw StateError('disk full');
    await super.save(profile);
  }
}

void main() {
  late FakeProfileRepository repository;
  late List<AppLanguage> appliedLanguages;
  late int savedCount;

  ProfileSetupController makeController([FakeProfileRepository? repo]) {
    return ProfileSetupController(
      saveUserProfile: SaveUserProfile(repo ?? repository, FakeTimezones()),
      timezones: FakeTimezones(),
      initialLanguage: AppLanguage.english,
      applyLanguage: (language) async => appliedLanguages.add(language),
      onSaved: () => savedCount++,
    );
  }

  setUp(() {
    repository = FakeProfileRepository();
    appliedLanguages = [];
    savedCount = 0;
  });

  group('starting state', () {
    test('has the defaults: taka, Dhaka, main modules, no Medicines', () {
      final c = makeController();
      expect(c.name.value, '');
      expect(c.currency.value, Currencies.bdt);
      expect(c.timezoneId.value, 'Asia/Dhaka');
      expect(c.language.value, AppLanguage.english);
      expect(c.modules, AppModule.main);
      expect(c.isSaving.value, isFalse);
      expect(c.canContinue, isTrue);
    });

    test('starts in the language it is given', () {
      final c = ProfileSetupController(
        saveUserProfile: SaveUserProfile(repository, FakeTimezones()),
        timezones: FakeTimezones(),
        initialLanguage: AppLanguage.bengali,
      );
      expect(c.language.value, AppLanguage.bengali);
    });
  });

  group('the name', () {
    test('the avatar shows the first letter, or nothing without a name', () {
      final c = makeController();
      expect(c.avatarInitial, isNull);

      c.setName('   ');
      expect(c.avatarInitial, isNull);

      c.setName(' christopher');
      expect(c.avatarInitial, 'C');
    });

    test('a Bengali name uses its first whole character, not half of it', () {
      final c = makeController()..setName('রিনা'); // র + ি are one character
      expect(c.avatarInitial, 'রি');
    });

    test('50 characters is fine, 51 is too long, spaces do not count', () {
      final c = makeController();
      c.setName('a' * 50);
      expect(c.nameTooLong, isFalse);
      c.setName('  ${'a' * 50}  ');
      expect(c.nameTooLong, isFalse);
      c.setName('a' * 51);
      expect(c.nameTooLong, isTrue);
    });

    test('a too-long name blocks Continue and nothing is saved', () async {
      final c = makeController()..setName('a' * 51);
      expect(c.canContinue, isFalse);

      await c.save();

      expect(repository.saveCalls, 0);
      expect(savedCount, 0);
    });
  });

  group('modules', () {
    test('a module can be switched off while another main one is on', () {
      final c = makeController()..toggleModule(AppModule.time);
      expect(c.modules, {AppModule.money, AppModule.health});
      expect(c.keepOneModuleHint.value, isFalse);
    });

    test('the last of Money, Time and Health cannot be switched off', () {
      final c = makeController()
        ..toggleModule(AppModule.time)
        ..toggleModule(AppModule.health)
        ..toggleModule(AppModule.money);

      expect(c.modules, {AppModule.money});
      expect(c.keepOneModuleHint.value, isTrue);
    });

    test('the hint goes away on the next change', () {
      final c = makeController()
        ..toggleModule(AppModule.time)
        ..toggleModule(AppModule.health)
        ..toggleModule(AppModule.money);
      expect(c.keepOneModuleHint.value, isTrue);

      c.toggleModule(AppModule.time); // switch one back on
      expect(c.keepOneModuleHint.value, isFalse);
      expect(c.modules, {AppModule.money, AppModule.time});
    });

    test('Medicines is optional and does not count as a main module', () {
      final c = makeController()..toggleModule(AppModule.medicines);
      expect(c.modules, contains(AppModule.medicines));

      // With Medicines on, the last main module is still protected.
      c
        ..toggleModule(AppModule.time)
        ..toggleModule(AppModule.health)
        ..toggleModule(AppModule.money);
      expect(c.modules, {AppModule.money, AppModule.medicines});
      expect(c.keepOneModuleHint.value, isTrue);

      // And Medicines itself can always be switched off.
      c.toggleModule(AppModule.medicines);
      expect(c.modules, {AppModule.money});
    });
  });

  group('language', () {
    test('choosing a language switches the whole app at once', () async {
      final c = makeController();
      await c.setLanguage(AppLanguage.bengali);

      expect(c.language.value, AppLanguage.bengali);
      expect(appliedLanguages, [AppLanguage.bengali]);
    });

    test('choosing the language already in use does nothing', () async {
      final c = makeController();
      await c.setLanguage(AppLanguage.english);
      expect(appliedLanguages, isEmpty);
    });
  });

  group('saving', () {
    test('saves exactly what was chosen, trimmed, and moves on', () async {
      final c = makeController()
        ..setName('  Rina  ')
        ..setCurrency(Currencies.byCode('USD')!)
        ..setTimezone('Asia/Kolkata');
      await c.setLanguage(AppLanguage.bengali);
      c
        ..toggleModule(AppModule.time)
        ..toggleModule(AppModule.medicines);

      await c.save();

      expect(repository.saved, isNotNull);
      expect(repository.saved!.name, 'Rina');
      expect(repository.saved!.currency.code, 'USD');
      expect(repository.saved!.timezoneId, 'Asia/Kolkata');
      expect(repository.saved!.language, AppLanguage.bengali);
      expect(repository.saved!.modules, {
        AppModule.money,
        AppModule.health,
        AppModule.medicines,
      });
      expect(savedCount, 1);
    });

    test('no name is saved as no name', () async {
      final c = makeController()..setName('   ');
      await c.save();
      expect(repository.saved!.name, isNull);
    });

    test('a second tap while saving does not save twice', () async {
      final slow = _SlowRepository();
      final c = makeController(slow);

      final first = c.save();
      expect(c.isSaving.value, isTrue);
      expect(c.canContinue, isFalse);
      final second = c.save(); // ignored
      slow.release.complete();
      await Future.wait([first, second]);

      expect(slow.saveCalls, 1);
      expect(savedCount, 1);
    });

    test('after a successful save, more taps cannot save again', () async {
      final c = makeController();
      await c.save();
      await c.save();
      await c.save();

      expect(repository.saveCalls, 1);
      expect(savedCount, 1);
    });

    test(
      'a failed save shows the error, stays here, and can be retried',
      () async {
        final failing = _FailingRepository();
        final c = makeController(failing);

        await c.save();
        expect(c.saveFailed.value, isTrue);
        expect(c.isSaving.value, isFalse);
        expect(savedCount, 0);
        expect(c.canContinue, isTrue);

        failing.shouldFail = false;
        await c.save();
        expect(c.saveFailed.value, isFalse);
        expect(failing.saved, isNotNull);
        expect(savedCount, 1);
      },
    );
  });
}
