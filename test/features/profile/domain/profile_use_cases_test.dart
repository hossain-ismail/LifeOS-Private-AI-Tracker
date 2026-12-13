import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/profile_rules.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../fakes.dart';

void main() {
  late FakeProfileRepository repository;
  late SaveUserProfile save;

  setUp(() {
    repository = FakeProfileRepository();
    save = SaveUserProfile(repository, FakeTimezones());
  });

  group('SaveUserProfile', () {
    test('saves a valid profile', () async {
      await save(UserProfile.defaults().withName('Rina'));
      expect(repository.saved!.name, 'Rina');
      expect(repository.saveCalls, 1);
    });

    test(
      'trims the name and turns an empty name into null before saving',
      () async {
        await save(UserProfile.defaults().withName('  Rina  '));
        expect(repository.saved!.name, 'Rina');

        await save(UserProfile.defaults().withName('   '));
        expect(repository.saved!.name, isNull);
      },
    );

    test('an invalid profile throws and saves NOTHING', () async {
      final bad = UserProfile.defaults().copyWith(modules: {});

      await expectLater(
        save(bad),
        throwsA(
          isA<InvalidProfileException>().having((e) => e.problems, 'problems', {
            ProfileProblem.noMainModule,
          }),
        ),
      );
      expect(repository.saveCalls, 0);
      expect(repository.saved, isNull);
    });

    test(
      'the rules are checked after trimming (spaces do not count)',
      () async {
        // 50 letters plus spaces is fine once the spaces are trimmed.
        await save(UserProfile.defaults().withName('  ${'a' * 50}  '));
        expect(repository.saved!.name, 'a' * 50);
      },
    );

    test('saving again replaces the profile', () async {
      await save(UserProfile.defaults().withName('First'));
      await save(
        UserProfile.defaults()
            .withName('Second')
            .copyWith(modules: {AppModule.money}),
      );
      expect(repository.saved!.name, 'Second');
      expect(repository.saved!.modules, {AppModule.money});
    });
  });

  group('GetUserProfile', () {
    test('is null before onboarding', () async {
      expect(await GetUserProfile(repository)(), isNull);
    });

    test('returns the saved profile', () async {
      await save(UserProfile.defaults().withName('Rina'));
      expect((await GetUserProfile(repository)())!.name, 'Rina');
    });
  });

  group('WatchUserProfile', () {
    test('emits null, then each saved profile', () async {
      final emitted = <UserProfile?>[];
      final subscription = WatchUserProfile(repository)().listen(emitted.add);

      await pumpEventQueue();
      await save(UserProfile.defaults().withName('A'));
      await pumpEventQueue();
      await save(UserProfile.defaults().withName('B'));
      await pumpEventQueue();
      await subscription.cancel();

      expect(emitted.map((p) => p?.name), [null, 'A', 'B']);
    });
  });
}
