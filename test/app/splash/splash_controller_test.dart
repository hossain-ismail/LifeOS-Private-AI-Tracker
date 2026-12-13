import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/splash/splash_controller.dart';

import 'fake_startup.dart';

void main() {
  test('waits for the minimum time even when startup is instant', () async {
    var navigated = 0;
    final controller = SplashController(
      startup: FakeStartup(() async {}),
      minimumDuration: const Duration(milliseconds: 300),
      navigateToNext: () => navigated++,
    );

    final clock = Stopwatch()..start();
    await controller.start();

    expect(navigated, 1);
    expect(clock.elapsedMilliseconds, greaterThanOrEqualTo(290));
  });

  test('waits for slow startup, longer than the minimum', () async {
    var navigated = 0;
    final controller = SplashController(
      startup: FakeStartup(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      ),
      minimumDuration: const Duration(milliseconds: 50),
      navigateToNext: () => navigated++,
    );

    final clock = Stopwatch()..start();
    await controller.start();

    expect(navigated, 1);
    expect(clock.elapsedMilliseconds, greaterThanOrEqualTo(290));
  });

  test('a failure shows the error state and does not move on', () async {
    var navigated = 0;
    final controller = SplashController(
      startup: FakeStartup(() async => throw StateError('no key')),
      minimumDuration: const Duration(milliseconds: 20),
      navigateToNext: () => navigated++,
    );

    await controller.start();

    expect(controller.status.value, SplashStatus.error);
    expect(navigated, 0);
  });

  test('retry after a failure can succeed and moves on', () async {
    var navigated = 0;
    var calls = 0;
    final controller = SplashController(
      startup: FakeStartup(() async {
        calls++;
        if (calls == 1) throw StateError('first attempt fails');
      }),
      minimumDuration: const Duration(milliseconds: 20),
      navigateToNext: () => navigated++,
    );

    await controller.start();
    expect(controller.status.value, SplashStatus.error);

    await controller.retry();
    expect(controller.status.value, SplashStatus.loading);
    expect(navigated, 1);
    expect(calls, 2);
  });
}
