import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/splash/splash_controller.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import 'fake_startup.dart';

void main() {
  /// Everything the controller did, in order, as readable text.
  late List<String> events;

  setUp(() => events = []);

  SplashController makeController({
    FakeStartup? startup,
    Future<UserProfile?> Function()? readProfile,
    Duration minimum = const Duration(milliseconds: 20),
  }) {
    return SplashController(
      startup: startup ?? FakeStartup(() async {}),
      minimumDuration: minimum,
      readProfile: readProfile ?? (() async => null),
      applyLanguage: (language) async =>
          events.add('language:${language.code}'),
      navigateTo: (route) => events.add('go:$route'),
    );
  }

  group('how long it stays', () {
    test('waits for the minimum time even when startup is instant', () async {
      final controller = makeController(
        minimum: const Duration(milliseconds: 300),
      );

      final clock = Stopwatch()..start();
      await controller.start();

      expect(events, ['go:${AppRoutes.welcome}']);
      expect(clock.elapsedMilliseconds, greaterThanOrEqualTo(290));
    });

    test('waits for slow startup, longer than the minimum', () async {
      final controller = makeController(
        startup: FakeStartup(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        ),
        minimum: const Duration(milliseconds: 50),
      );

      final clock = Stopwatch()..start();
      await controller.start();

      expect(events, isNotEmpty);
      expect(clock.elapsedMilliseconds, greaterThanOrEqualTo(290));
    });
  });

  group('where it sends the user', () {
    test('a new user (no profile yet) goes to the welcome screen', () async {
      await makeController(readProfile: () async => null).start();
      expect(events, ['go:${AppRoutes.welcome}']);
    });

    test('a returning user goes to the app', () async {
      await makeController(readProfile: () async => UserProfile.defaults())
          .start();
      expect(events.last, 'go:${AppRoutes.shell}');
    });

    test(
      "a returning user's language is applied BEFORE the app opens",
      () async {
        final bengali = UserProfile.defaults(language: AppLanguage.bengali);
        await makeController(readProfile: () async => bengali).start();

        expect(events, ['language:bn', 'go:${AppRoutes.shell}']);
      },
    );

    test('a new user changes no language (nothing is saved yet)', () async {
      await makeController(readProfile: () async => null).start();
      expect(events.where((e) => e.startsWith('language')), isEmpty);
    });

    test('the profile is read only after startup has finished', () async {
      var startupDone = false;
      var readBeforeStartup = false;
      final controller = makeController(
        startup: FakeStartup(() async {
          await Future<void>.delayed(const Duration(milliseconds: 40));
          startupDone = true;
        }),
        readProfile: () async {
          if (!startupDone) readBeforeStartup = true;
          return UserProfile.defaults();
        },
      );

      await controller.start();

      expect(
        readBeforeStartup,
        isFalse,
        reason: 'the database is not open yet',
      );
      expect(startupDone, isTrue);
    });

    test(
      'the user keeps the modules they chose (it only decides the route)',
      () async {
        final profile = UserProfile.defaults().copyWith(
          modules: {AppModule.money},
        );
        await makeController(readProfile: () async => profile).start();
        expect(events.last, 'go:${AppRoutes.shell}');
      },
    );
  });

  group('when something fails', () {
    test('a startup failure shows the error and does not move on', () async {
      final controller = makeController(
        startup: FakeStartup(() async => throw StateError('no key')),
      );

      await controller.start();

      expect(controller.status.value, SplashStatus.error);
      expect(events, isEmpty);
    });

    test(
      'failing to read the profile is the same: error, no navigation',
      () async {
        final controller = makeController(
          readProfile: () async => throw StateError('damaged'),
        );

        await controller.start();

        expect(controller.status.value, SplashStatus.error);
        expect(events, isEmpty);
      },
    );

    test('retry after a failure can succeed and moves on', () async {
      var calls = 0;
      final controller = makeController(
        startup: FakeStartup(() async {
          calls++;
          if (calls == 1) throw StateError('first attempt fails');
        }),
        readProfile: () async => UserProfile.defaults(),
      );

      await controller.start();
      expect(controller.status.value, SplashStatus.error);

      await controller.retry();
      expect(controller.status.value, SplashStatus.loading);
      expect(events.last, 'go:${AppRoutes.shell}');
      expect(calls, 2);
    });

    test('a profile that cannot be read can be retried too', () async {
      var reads = 0;
      final controller = makeController(
        readProfile: () async {
          reads++;
          if (reads == 1) throw StateError('locked');
          return null;
        },
      );

      await controller.start();
      expect(controller.status.value, SplashStatus.error);

      await controller.retry();
      expect(events, ['go:${AppRoutes.welcome}']);
    });
  });
}
